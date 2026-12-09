#!/usr/bin/env bash
# Builds a small project in the empty workspace. Runs only with --scaffold.
source "$(dirname "${BASH_SOURCE[0]}")/../lib.sh"
angular_app 20.1.0
cat > src/app/payment.service.ts <<'J'
import { HttpClient } from '@angular/common/http';
import { Injectable, inject } from '@angular/core';
import { Observable } from 'rxjs';

export interface Payment { email: string; confirmEmail: string; amount: number; }

@Injectable({ providedIn: 'root' })
export class PaymentService {
  private http = inject(HttpClient);
  pay(payment: Payment): Observable<{ id: string }> {
    return this.http.post<{ id: string }>('/api/payments', payment);
  }
}
J
finish
