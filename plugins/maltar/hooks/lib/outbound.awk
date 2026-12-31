# Reads one shell command on stdin. Prints a short description of the first call in it that
# writes to something outside the machine, or nothing. Used by confirm-outbound.sh.
#
# Splits the command the way a shell would: quotes, $( ), backticks, subshells, comments and
# here-documents. Why: a plain split on ";" and "&" cuts a quoted URL such as "https://x/?a=1&b=2"
# in two, and the write after it is missed.
#
# Set ps=1 for a PowerShell command, which escapes with a backtick, has here-strings instead of
# here-documents and "{ }" blocks, and its own web commands. Set win=1 on Windows, where GH and
# gh.exe are both gh.
#
# Plain POSIX awk, so it runs on macOS too.

{ text = text $0 "\n" }
END { scan(text, 0) }

function base(w) {
  if (ps || win) { gsub(/\\/, "/", w); w = tolower(w) }
  sub(/\.exe$/, "", w)  # on every system, because WSL runs .exe programs too
  sub(/^.*\//, "", w); return w
}
function queue(s, m) { Q[++nq] = s "\n"; QM[nq] = m }
function rest(i, m,   s) { for (s = ""; i <= m; i++) s = s " " T[i]; return s }
function clean(s) { gsub(/[^ -~]/, " ", s); return substr(s, 1, 120) }
function found(s) { print clean(s); done = 1; exit }

# Finish the word, then the call, at nesting depth d.
function word(d) { if (has[d]) { W[d, ++n[d]] = cur[d]; cur[d] = ""; has[d] = 0 } }
function call(d,   i, m) {
  word(d); m = n[d]; n[d] = 0
  if (!m) return
  delete T
  for (i = 1; i <= m; i++) T[i] = W[d, i]
  check(m)
}
function open(k) { depth++; kind[depth] = k; n[depth] = 0; cur[depth] = ""; has[depth] = 0; quote[depth] = ""; brace[depth] = 0 }

function scan(s, level,   i, len, c, two, q, j, tag, strip, nh, line, e, k) {
  depth = 0; open("top"); len = length(s); nh = 0
  for (i = 1; i <= len; i++) {
    c = substr(s, i, 1); two = substr(s, i, 2); q = quote[depth]
    if (q == "'") { if (c == "'") quote[depth] = ""; else cur[depth] = cur[depth] c; continue }
    if (ps) {
      if (c == "`") {
        i++; c = substr(s, i, 1)
        if (c != "\n") { cur[depth] = cur[depth] c; has[depth] = 1 }
        continue
      }
      # Here-string: everything up to a line that starts with the closing quote.
      if (q == "" && (two == "@'" || two == "@\"") && substr(s, i + 2, 1) == "\n") {
        e = index(substr(s, i + 2), "\n" substr(two, 2, 1) "@"); if (!e) e = len
        cur[depth] = cur[depth] substr(s, i + 3, e - 2); has[depth] = 1; i += e + 3; continue
      }
      if (q == "" && two == "<#") {
        word(depth); e = index(substr(s, i + 2), "#>"); i = e ? i + 2 + e : len; continue
      }
      # A brace inside a word (repos/{owner}, ${x}) or a table (@{ a = 1; b = 2 }) is text, and
      # so is everything up to its end. Any other brace is a block.
      if (q == "" && c == "{") {
        if (brace[depth] || (has[depth] && cur[depth] ~ /[$@]$|\//)) brace[depth]++
        else { call(depth); if (done) return; continue }
      }
      if (q == "" && c == "}") {
        if (brace[depth]) brace[depth]--
        else { call(depth); if (done) return; continue }
      }
      # A comment in a table can hold a quote or a brace, so skip it.
      if (q == "" && brace[depth] && c == "#" && cur[depth] ~ /[ {]$/) {
        while (i < len && substr(s, i + 1, 1) != "\n") i++
        continue
      }
      if (q == "" && brace[depth] && c ~ /[ \t\n;&|<>]/) { cur[depth] = cur[depth] " "; continue }
      # ( ) inside a call is one of its arguments, so the call goes on after it.
      if (q == "" && c == "(") {
        if (!brace[depth]) word(depth)
        has[depth] = 1; cur[depth] = cur[depth] "$SUB"; open("("); continue
      }
    }
    if (!ps && c == "\\") {
      i++; c = substr(s, i, 1)
      # Inside double quotes the shell keeps a backslash that has nothing to escape.
      if (q == "\"" && c !~ /[$`"\\\n]/) cur[depth] = cur[depth] "\\"
      if (c != "\n") { cur[depth] = cur[depth] c; has[depth] = 1 }
      continue
    }
    if (q == "$") { if (c == "'") quote[depth] = ""; else cur[depth] = cur[depth] c; continue }
    if (two == "$(") { has[depth] = 1; cur[depth] = cur[depth] "$SUB"; open("("); i++; continue }
    if (c == "`") {
      if (kind[depth] == "`") { call(depth); if (done) return; depth-- }
      else { has[depth] = 1; cur[depth] = cur[depth] "$SUB"; open("`") }
      continue
    }
    if (c == "\"") { quote[depth] = (q == "\"") ? "" : "\""; has[depth] = 1; continue }
    if (q == "\"") { cur[depth] = cur[depth] c; continue }
    if (c == "'") { quote[depth] = "'"; has[depth] = 1; continue }
    if (!ps && two == "$'") { quote[depth] = "$"; has[depth] = 1; i++; continue }
    if (c == "#" && !has[depth]) { while (i < len && substr(s, i + 1, 1) != "\n") i++; continue }
    if (!ps && substr(s, i, 3) == "<<<") { word(depth); i += 2; continue }
    if (!ps && two == "<<") {
      word(depth); i += 2; strip = 0
      if (substr(s, i, 1) == "-") { strip = 1; i++ }
      while (substr(s, i, 1) ~ /[ \t]/) i++
      tag = ""
      while (i <= len && substr(s, i, 1) !~ /[ \t\n;&|<>()]/) { tag = tag substr(s, i, 1); i++ }
      gsub(/["'\\]/, "", tag); i--
      if (tag != "") { nh++; H[nh] = tag; HS[nh] = strip }
      continue
    }
    if (c == "\n" && nh) {
      call(depth); if (done) return
      for (k = 1; k <= nh; k++)
        while (i < len) {
          e = index(substr(s, i + 1), "\n"); if (!e) e = len - i + 1
          line = substr(s, i + 1, e - 1); i += e
          if (HS[k]) sub(/^\t+/, "", line)
          if (line == H[k]) break
        }
      nh = 0; continue
    }
    if (c == "(") { call(depth); if (done) return; open("("); continue }
    if (c == ")") { call(depth); if (done) return; if (kind[depth] == "(") depth--; continue }
    # "&" inside a redirection (2>&1, &>file) does not end the call.
    if (c == "&" && (substr(s, i + 1, 1) == ">" || substr(s, i - 1, 1) == ">")) { word(depth); continue }
    if (c ~ /[;&|\n]/) { call(depth); if (done) return; continue }
    if (c ~ /[ \t<>]/) { word(depth); continue }
    cur[depth] = cur[depth] c; has[depth] = 1
  }
  while (depth > 0) { call(depth); if (done) return; depth-- }
  # Commands quoted inside "bash -c", eval or "powershell -Command", up to three levels down.
  while (level < 3 && nq > 0) { j = Q[nq]; ps = QM[nq--]; scan(j, level + 1); if (done) return }
}

function check(m,   i, w, j, s, t) {
  i = 1
  while (i <= m && (T[i] ~ /^[A-Za-z_][A-Za-z0-9_]*=/ || T[i] ~ /^(if|then|elif|else|do|while|until|!|\{)$/)) i++
  if (ps) {
    if (tolower(T[i]) == "return" || T[i] == ".") i++
    # "$x = call", with or without the spaces.
    if (T[i] ~ /^(\[[^]]*\])?\$[A-Za-z_][A-Za-z0-9_:.]*[+]?(=|$)/) {
      t = T[i]
      if (t !~ /=/ && T[i + 1] ~ /^[+]?=/) t = T[++i]
      if (t ~ /=/) { sub(/^[^=]*=/, "", t); if (t == "") i++; else T[i] = t }
    }
  }
  if (i > m) return
  if (base(T[i]) ~ /^(sudo|env|command|time|exec|nohup|nice|xargs|timeout|stdbuf|caffeinate)$/) {
    for (i++; i <= m; i++) if (base(T[i]) ~ /^(gh|curl|wget|bash|sh|zsh|dash|eval)$/) break
    if (i > m) return
  }
  w = base(T[i])
  if (w == "gh") gh(i + 1, m)
  else if (w == "curl" || w == "wget") {
    # Windows PowerShell runs these two names as Invoke-WebRequest.
    if (ps && tolower(T[i]) == w && webstyle(i + 1, m)) web(w, i + 1, m)
    else http(w, i + 1, m)
  }
  else if (ps && w ~ /^(irm|iwr|invoke-restmethod|invoke-webrequest)$/) web(w, i + 1, m)
  else if (ps && w == "send-mailmessage") found("Send-MailMessage")
  else if (ps && w ~ /^(start-process|saps|start)$/) {
    s = ""
    for (j = i + 1; j <= m; j++) if (tolower(T[j]) !~ /^-(filepath|argumentlist|args|wait|nonewwindow|passthru)$/) s = s " " T[j]
    gsub(/,/, " ", s); queue(s, 1)
  }
  else if (ps && w ~ /^(iex|invoke-expression)$/) queue(rest(i + 1, m), 1)
  else if (w == "eval") queue(rest(i + 1, m), 0)
  else if (w == "powershell" || w == "pwsh") {
    for (j = i + 1; j <= m; j++) if (tolower(T[j]) ~ /^-c[a-z]*$/) { queue(rest(j + 1, m), 1); return }
    for (j = i + 1; j <= m; j++) if (T[j] !~ /^-/) { queue(rest(j, m), 1); return }
  }
  else if (w == "cmd") {
    for (j = i + 1; j < m; j++) if (T[j] ~ /^\/\/?[cCkK]$/) { queue(rest(j + 1, m), 1); return }
  }
  else if (w ~ /^(bash|sh|zsh|dash)$/)
    for (j = i + 1; j < m; j++) if (T[j] ~ /^-[a-z]*c$/) { queue(T[j + 1], 0); break }
}

# True when curl or wget is called with Invoke-WebRequest's parameters.
function webstyle(i, m) {
  for (; i <= m; i++)
    if (tolower(T[i]) ~ /^(-(method|body|uri|infile|outfile|form|headers|contenttype|usebasicparsing|timeoutsec|websession|credential)(:.*)?|@[a-z_].*)$/) return 1
  return 0
}

# Invoke-RestMethod and Invoke-WebRequest. Without -Method they send a GET, body or not.
function web(tool, i, m,   t, o, v, method, first) {
  method = ""; first = ""
  for (; i <= m; i++) {
    t = T[i]
    # Parameters kept in a variable cannot be read here, so they count as a write.
    if (t ~ /^@[A-Za-z_]/) { found(tool " with parameters in " t); return }
    if (t ~ /^-[A-Za-z]/) {
      o = tolower(t); v = ""
      if (o ~ /:/) { v = t; sub(/^[^:]*:/, "", v); sub(/:.*$/, "", o) }
      else if (o !~ /^-(usebasicparsing|usedefaultcredentials|verbose|debug|disable.*|skip.*|passthru|allow.*|resume|preserve.*)$/ && T[i + 1] !~ /^-/) v = T[++i]
      if (o ~ /^-(me[a-z]*|cu[a-z]*)$/) method = toupper(v)
      else if (o ~ /^-(u|ur|uri)$/) first = v
      continue
    }
    if (first == "") first = t
  }
  if (method == "" || method ~ /^(GET|HEAD|OPTIONS|DEFAULT)$/ || (first != "" && islocal(first))) return
  sub(/\?.*$/, "", first); sub(/\/\/[^\/@]*@/, "//", first)
  found(tool " " method " " first)
}

function gh(i, m,   a, b, repo, args, k) {
  repo = ""; k = 0
  for (; i <= m; i++) {
    if (T[i] == "-R" || T[i] == "--repo") { repo = T[++i]; continue }
    if (T[i] ~ /^--repo=/) { repo = substr(T[i], 8); continue }
    if (T[i] ~ /^-/) { if (k < 2) continue; break }
    A[++k] = T[i]
    if (k == 1 && T[i] == "api") { api(i + 1, m); return }
    if (k == 3) break
  }
  if (k < 2) return
  a = A[1]; b = A[2]
  for (; i <= m; i++) if (T[i] == "-R" || T[i] == "--repo") repo = T[i + 1]
  # Not here on purpose: "pr create", "pr edit" and "issue edit". A run does those as part of
  # shipping, after git-ship has asked, and the ticket adapter edits labels at every stage.
  if ((a == "pr" && b ~ /^(comment|merge|close|reopen|review)$/) ||
      (a == "issue" && b ~ /^(create|comment|close|reopen|delete|transfer)$/) ||
      (a == "release" && b ~ /^(create|delete|edit|upload)$/) ||
      (a == "repo" && b ~ /^(create|delete|archive|rename|edit)$/) ||
      (a == "gist" && b ~ /^(create|delete|edit)$/) ||
      (a == "workflow" && b == "run") ||
      ((a == "secret" || a == "variable") && b ~ /^(set|delete)$/))
    found("gh " a " " b (k > 2 ? " " A[3] : "") (repo != "" ? " in " repo : ""))
}

function api(i, m,   method, data, path, mutation, t, v) {
  method = ""; data = 0; path = ""; mutation = 0
  for (; i <= m; i++) {
    t = T[i]
    if (t == "-X" || t == "--method") { method = T[++i]; continue }
    if (t ~ /^--method=/) { method = substr(t, 10); continue }
    if (t ~ /^-X./) { method = substr(t, 3); sub(/^=/, "", method); continue }
    if (t ~ /^(-f|-F|--field|--raw-field|--input)$/) {
      data = 1; v = T[++i]; if (t == "--input") v = "query=@" v
    } else if (t ~ /^(-[fF].|--field=|--raw-field=|--input=)/) {
      data = 1; v = t; sub(/^(-[fF]=?|--field=|--raw-field=)/, "", v); if (t ~ /^--input=/) v = "query=@"
    } else if (t ~ /^(-H|--header|-q|--jq|-t|--template|--hostname|--cache|-p|--preview)$/) { i++; continue }
    else { if (t !~ /^-/ && path == "") path = t; continue }
    # A query kept in a file or a variable cannot be read here, so it counts as a mutation.
    if (v ~ /^query=[ \t\n]*mutation/ || v ~ /[^A-Za-z]mutation[^A-Za-z]/ || v ~ /^query=[@$]/) mutation = 1
  }
  method = toupper(method)
  if (path == "graphql") { if (mutation) found("gh api graphql mutation"); return }
  if (method == "" && data) method = "POST"
  if (method != "" && method !~ /^(GET|HEAD)$/) found("gh api " method " " path)
}

function islocal(u) {
  return u ~ /^(https?:\/\/)?(localhost|[A-Za-z0-9-]+\.localhost|127\.0\.0\.1|0\.0\.0\.0|\[::1\])(:[^\/?@]*)?([\/?].*)?$/
}

function http(tool, i, m,   t, method, data, get, urls, remote, first, o, p, v, takes) {
  method = ""; data = 0; get = 0; remote = 0; first = ""
  takes = "AbcCdDeEFhHKmoPQrtTuUwxXyYz"
  for (; i <= m; i++) {
    t = T[i]
    if (tool == "wget") {
      if (t ~ /^--(post-data|post-file|body-data|body-file)(=|$)/) { data = 1; if (t !~ /=/) i++; continue }
      if (t ~ /^--method(=|$)/) { if (t ~ /=/) { method = t; sub(/^[^=]*=/, "", method) } else method = T[++i]; continue }
      if (t ~ /^(-O|-o|-P|-U|--header|--user|--password)$/) { i++; continue }
    } else if (t ~ /^--/) {
      o = t; v = ""; if (o ~ /=/) { v = o; sub(/^[^=]*=/, "", v); sub(/=.*$/, "", o) }
      if (o == "--get") { get = 1; continue }
      if (o == "--url") { t = (v != "") ? v : T[++i] }
      else if (o == "--request") { method = (v != "") ? v : T[++i]; continue }
      else if (o ~ /^--(data.*|json|form|form-string|upload-file)$/) { data = 1; if (t !~ /=/ || o == t) i++; continue }
      else if (o ~ /^--(header|output|user|max-time|retry|retry-delay|connect-timeout|cookie|cookie-jar|user-agent|write-out|cacert|cert|key|referer|output-dir|dump-header|range|config|proxy|resolve|connect-to)$/) { if (o == t) i++; continue }
      else continue
    } else if (t ~ /^-./) {
      for (p = 2; p <= length(t); p++) {
        o = substr(t, p, 1)
        if (o == "G") get = 1
        if (!index(takes, o)) continue
        v = substr(t, p + 1); if (v == "") v = T[++i]
        if (o == "X") method = v
        if (o == "d" || o == "F" || o == "T") data = 1
        break
      }
      continue
    }
    if (t ~ /^-/ || t == "") continue
    if (first == "" || (!remote && !islocal(t))) first = t
    if (!islocal(t)) remote = 1
  }
  method = toupper(method)
  if (method == "" && data && !get) method = "POST"
  if (method == "" || method ~ /^(GET|HEAD|OPTIONS)$/ || !remote) return
  # Why: the prompt shows this text, and a query string or user:password can hold a secret.
  sub(/\?.*$/, "", first); sub(/\/\/[^\/@]*@/, "//", first)
  found(tool " " method " " first)
}
