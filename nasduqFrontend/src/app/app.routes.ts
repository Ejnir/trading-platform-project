import { Routes } from '@angular/router';
import { Dashboard } from './dashboard/dashboard';

export const routes: Routes = [
    {
        path: "",
        redirectTo: 'dashboard', pathMatch: 'full'
    },
    {
        path: "dashboard",
        component: Dashboard
    },
    {
        path: "login",
        loadComponent: () => import('./login/login').then((m) => m.Login)
    },
    {
        path: "orders",
        loadComponent: () => import('./orders/orders').then((m) => m.Orders)
    },
];
