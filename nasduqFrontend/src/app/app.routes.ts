import { Routes } from '@angular/router';
import { Home } from './Home/home';
import { authGuard, guestGuard, hasAccountGuard, investorGuard } from './auth/auth.guard';

const protectedRoutes: Routes = [
    {
        path: "dashboard",
        component: Home
    },
    {
        path: "orders",
        canActivate: [investorGuard],
        loadComponent: () => import('./orders/order-list').then((m) => m.OrderList)
    },
    {
        path: "orders/new",
        canActivate: [investorGuard],
        loadComponent: () => import('./orders/orders').then((m) => m.Orders)
    },
    {
        path: "accounts",
        loadComponent: () => import('./accounts/accounts').then((m) => m.Accounts)
    },
    {
        path: "holdings",
        canActivate: [investorGuard],
        loadComponent: () => import('./holdings/holdings').then((m) => m.Holdings)
    },
    {
        path: "insights",
        loadComponent: () => import('./insights/insights').then((m) => m.Insights)
    },
    {
        path: "deposit",
        loadComponent: () => import('./deposit/deposit').then((m) => m.Deposit)
    },
    {
        path: "instruments",
        loadComponent: () => import('./instruments/instruments').then((m) => m.Instruments)
    },
    {
        path: "markets",
        loadComponent: () => import('./markets/markets').then((m) => m.Markets)
    },
    {
        path: "news",
        loadComponent: () => import('./news/news').then((m) => m.News)
    },
    {
        path: "profile",
        loadComponent: () => import('./profile/profile').then((m) => m.Profile)
    },
    {
        path: "settings",
        loadComponent: () => import('./settings/settings').then((m) => m.Settings)
    },
    {
        path: '**',
        loadComponent: () => import('./page-not-found/page-not-found').then((m) => m.PageNotFound)
    },
];

export const routes: Routes = [
    {
        path: "",
        pathMatch: 'full',
        canActivate: [guestGuard],
        loadComponent: () => import('./welcome/welcome').then((m) => m.Welcome)
    },
    {
        path: "login",
        loadComponent: () => import('./auth/login/login').then((m) => m.Login)
    },
    {
        path: "register",
        loadComponent: () => import('./auth/register/register').then((m) => m.Register)
    },
    {
        path: "create-account",
        canActivate: [authGuard],
        loadComponent: () => import('./auth/create-account/create-account').then((m) => m.CreateAccount)
    },
    {
        path: "",
        canActivate: [authGuard, hasAccountGuard],
        children: protectedRoutes
    },
];
