import { Routes } from '@angular/router';
import { PAGE_ROLES } from './auth/access';
import { adminRestrictGuard, authGuard, guestGuard, hasAccountGuard, nonAdminGuard, roleGuard } from './auth/auth.guard';

const protectedRoutes: Routes = [
    {
        path: "dashboard",
        canActivate: [roleGuard(PAGE_ROLES.dashboard)],
        loadComponent: () => import('./Home/home').then((m) => m.Home)
    },
    {
        path: "orders",
        canActivate: [roleGuard(PAGE_ROLES.orders)],
        loadComponent: () => import('./orders/order-list').then((m) => m.OrderList)
    },
    {
        path: "orders/new",
        canActivate: [roleGuard(PAGE_ROLES.newOrder)],
        loadComponent: () => import('./orders/orders').then((m) => m.Orders)
    },
    {
        path: "accounts",
        loadComponent: () => import('./accounts/accounts').then((m) => m.Accounts)
    },
    {
        path: "holdings",
        canActivate: [roleGuard(PAGE_ROLES.holdings)],
        loadComponent: () => import('./holdings/holdings').then((m) => m.Holdings)
    },
    {
        path: "insights",
        canActivate: [roleGuard(PAGE_ROLES.insights)],
        loadComponent: () => import('./insights/insights').then((m) => m.Insights)
    },
    {
        path: "deposit",
        canActivate: [roleGuard(PAGE_ROLES.deposit)],
        loadComponent: () => import('./deposit/deposit').then((m) => m.Deposit)
    },
    {
        path: "instruments",
        canActivate: [roleGuard(PAGE_ROLES.instruments)],
        loadComponent: () => import('./instruments/instruments').then((m) => m.Instruments)
    },
    {
        path: "markets",
        loadComponent: () => import('./markets/markets').then((m) => m.Markets)
    },
    {
        path: "news",
        canActivate: [roleGuard(PAGE_ROLES.news)],
        loadComponent: () => import('./news/news').then((m) => m.News)
    },
    {
        path: "users",
        canActivate: [roleGuard(PAGE_ROLES.users)],
        loadComponent: () => import('./users/users').then((m) => m.Users)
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
        path: "not-found",
        loadComponent: () => import('./page-not-found/page-not-found').then((m) => m.PageNotFound)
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
        canActivate: [guestGuard],
        loadComponent: () => import('./auth/login/login').then((m) => m.Login)
    },
    {
        path: "register",
        canActivate: [guestGuard],
        loadComponent: () => import('./auth/register/register').then((m) => m.Register)
    },
    {
        path: "create-account",
        canActivate: [authGuard, nonAdminGuard],
        loadComponent: () => import('./auth/create-account/create-account').then((m) => m.CreateAccount)
    },
    {
        path: "",
        canActivate: [authGuard, hasAccountGuard],
        canActivateChild: [adminRestrictGuard],
        children: protectedRoutes
    },
];
