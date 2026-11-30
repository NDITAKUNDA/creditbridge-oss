import { Routes } from '@angular/router';
import { Login } from './pages/auth/login/login';
import { ForgotPassword } from './pages/auth/forgot-password/forgot-password';
import { ResetPassword } from './pages/auth/reset-password/reset-password';
import { Signup } from './pages/auth/signup/signup';
import { Dashboard } from './pages/dashboard/dashboard';

// Dashboard child pages
import { Overview } from './pages/dashboard/overview/overview';
import { UsersList } from './pages/dashboard/users/users-list';
import { UserForm } from './pages/dashboard/users/user-form';
import { UserDetail } from './pages/dashboard/users/user-detail';
import { TransactionsList } from './pages/dashboard/transactions/transactions-list';
import { TransactionForm } from './pages/dashboard/transactions/transaction-form';
import { BulkImport } from './pages/dashboard/transactions/bulk-import';
import { TransactionStatistics } from './pages/dashboard/transactions/transaction-statistics';
import { TransactionsCategorized } from './pages/dashboard/transactions/transactions-categorized';
import { MyScore } from './pages/dashboard/credit-scores/my-score';
import { ScoreHistory } from './pages/dashboard/credit-scores/score-history';
import { ScoreInsights } from './pages/dashboard/credit-scores/score-insights';
import { LendersList } from './pages/dashboard/lenders/lenders-list';
import { LenderForm } from './pages/dashboard/lenders/lender-form';
import { LenderDetail } from './pages/dashboard/lenders/lender-detail';
import { ConsentPage } from './pages/dashboard/consent/consent-page';
import { ApplicationsList } from './pages/dashboard/credit-applications/applications-list';
import { ApplicationForm } from './pages/dashboard/credit-applications/application-form';
import { MyApplications } from './pages/dashboard/credit-applications/my-applications';
import { ApplicationDetail } from './pages/dashboard/credit-applications/application-detail';
import { AuditLog } from './pages/dashboard/audit-log/audit-log';
import { CurrenciesPage } from './pages/dashboard/settings/currencies/currencies-page';
import { ProvidersPage } from './pages/dashboard/settings/providers/providers-page';

export const routes: Routes = [
    { path: '', component: Login },
    { path: 'signup', component: Signup },
    { path: 'forgot-password', component: ForgotPassword },
    { path: 'reset-password', component: ResetPassword },
    {
        path: 'dashboard',
        component: Dashboard,
        children: [
            { path: '', redirectTo: 'overview', pathMatch: 'full' },
            { path: 'overview', component: Overview },

            // Users — specific routes before :id param
            { path: 'users', component: UsersList },
            { path: 'users/create', component: UserForm },
            { path: 'users/:id', component: UserDetail },
            { path: 'users/:id/edit', component: UserForm },

            // Transactions — specific routes before :id param
            { path: 'transactions', component: TransactionsList },
            { path: 'transactions/create', component: TransactionForm },
            { path: 'transactions/bulk-import', component: BulkImport },
            { path: 'transactions/statistics', component: TransactionStatistics },
            { path: 'transactions/categorized', component: TransactionsCategorized },
            { path: 'transactions/:id/edit', component: TransactionForm },

            // Credit Scores
            { path: 'credit-scores/me', component: MyScore },
            { path: 'credit-scores/history', component: ScoreHistory },
            { path: 'credit-scores/insights', component: ScoreInsights },

            // Lenders — specific routes before :id param
            { path: 'lenders', component: LendersList },
            { path: 'lenders/create', component: LenderForm },
            { path: 'lenders/:id', component: LenderDetail },
            { path: 'lenders/:id/edit', component: LenderForm },

            // Consent
            { path: 'consent', component: ConsentPage },

            // Credit Applications — specific routes before :id param
            { path: 'credit-applications', component: ApplicationsList },
            { path: 'credit-applications/apply', component: ApplicationForm },
            { path: 'credit-applications/my', component: MyApplications },
            { path: 'credit-applications/:id', component: ApplicationDetail },

            // Admin
            { path: 'audit-log', component: AuditLog },

            // Settings
            { path: 'settings/currencies', component: CurrenciesPage },
            { path: 'settings/providers', component: ProvidersPage },
        ],
    },
    { path: '**', redirectTo: '' },
];
