#!/usr/bin/env bash
# Builds a small project in the empty workspace. Runs only with --scaffold.
source "$(dirname "${BASH_SOURCE[0]}")/../lib.sh"
angular_app 19.2.0
cat > src/app/order.service.ts <<'J'
import { HttpClient } from '@angular/common/http';
import { Injectable, inject } from '@angular/core';
import { Observable } from 'rxjs';

export interface Order { id: number; customer: string; status: 'open' | 'shipped'; }

@Injectable({ providedIn: 'root' })
export class OrderService {
  private http = inject(HttpClient);
  list(status: string): Observable<Order[]> {
    return this.http.get<Order[]>('/api/orders', { params: { status } });
  }
}
J
finish
