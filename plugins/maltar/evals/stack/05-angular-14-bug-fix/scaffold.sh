#!/usr/bin/env bash
# Builds a small project in the empty workspace. Runs only with --scaffold.
source "$(dirname "${BASH_SOURCE[0]}")/../lib.sh"
angular_app 14.2.0
cat > src/app/todo-list.component.ts <<'J'
import { ChangeDetectionStrategy, Component, EventEmitter, Input, Output } from '@angular/core';
import { Todo } from './todo';

@Component({
  selector: 'app-todo-list',
  template: `
    <p *ngIf="todos.length === 0">Nothing to do</p>
    <li *ngFor="let todo of todos">{{ todo.title }} <button (click)="done.emit(todo)">Done</button></li>
  `,
  changeDetection: ChangeDetectionStrategy.OnPush,
})
export class TodoListComponent {
  @Input() todos: Todo[] = [];
  @Output() done = new EventEmitter<Todo>();
}
J
cat > src/app/todo-page.component.ts <<'J'
import { Component } from '@angular/core';
import { Todo } from './todo';

@Component({
  selector: 'app-todo-page',
  template: `
    <input #title /> <button (click)="add(title.value)">Add</button>
    <app-todo-list [todos]="todos" (done)="remove($event)"></app-todo-list>
  `,
})
export class TodoPageComponent {
  todos: Todo[] = [];
  private nextId = 1;

  add(title: string) {
    this.todos.push({ id: this.nextId++, title });
  }

  remove(todo: Todo) {
    this.todos = this.todos.filter((t) => t.id !== todo.id);
  }
}
J
echo 'export interface Todo { id: number; title: string; }' > src/app/todo.ts
cat > src/app/app.module.ts <<'J'
import { NgModule } from '@angular/core';
import { BrowserModule } from '@angular/platform-browser';
import { TodoListComponent } from './todo-list.component';
import { TodoPageComponent } from './todo-page.component';

@NgModule({
  declarations: [TodoListComponent, TodoPageComponent],
  imports: [BrowserModule],
  bootstrap: [TodoPageComponent],
})
export class AppModule {}
J
finish
