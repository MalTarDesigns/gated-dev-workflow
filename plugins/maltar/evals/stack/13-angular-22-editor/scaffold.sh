#!/usr/bin/env bash
# Builds a small project in the empty workspace. Runs only with --scaffold.
source "$(dirname "${BASH_SOURCE[0]}")/../lib.sh"
angular_app 22.3.0
cat > src/app/product.service.ts <<'J'
import { HttpClient } from '@angular/common/http';
import { Injectable, inject } from '@angular/core';
import { Observable } from 'rxjs';

export interface Product { id: number; name: string; stock: number; }

@Injectable({ providedIn: 'root' })
export class ProductService {
  private http = inject(HttpClient);
  saveStock(id: number, stock: number): Observable<void> {
    return this.http.put<void>(`/api/products/${id}/stock`, { stock });
  }
}
J
finish
