import { Routes } from '@angular/router';
import { Home } from './Home/home';
import { Login } from './auth/login/login';

export const routes: Routes = [
    {
        path: "",
        redirectTo: 'login', pathMatch: 'full'
    },
    {
        path: "dashboard",
        component: Home
    },
    {
        path: "login",
        loadComponent: () => import('./auth/login/login').then((m) => m.Login)
    },
    {
        path: "orders",
        loadComponent: () => import('./orders/order-list').then((m) => m.OrderList)
    },
    {
        path: "orders/new",
        loadComponent: () => import('./orders/orders').then((m) => m.Orders)
    },
    {
        path: "accounts",
        loadComponent: () => import('./accounts/accounts').then((m) => m.Accounts)
    },
    {
        path: "holdings",
        loadComponent: () => import('./holdings/holdings').then((m) => m.Holdings)
    },
    {
        path: "insights",
        loadComponent: () => import('./insights/insights').then((m) => m.Insights)
    },
    {
        path: "markets",
        loadComponent: () => import('./markets/markets').then((m) => m.Markets)
    },
    {
        path: "news",
        loadComponent: () => import('./news/news').then((m) => m.News)
    },
];
