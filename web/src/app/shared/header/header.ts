import { Component, inject } from '@angular/core';
import { Router, NavigationEnd } from '@angular/router';
import { Subscription } from 'rxjs';
import { filter } from 'rxjs/operators';
import { UserSessionInfoDto } from '../../contracts/auth/UserSessionInfoDto';
import { ToastService } from '../../services/toast-service';

interface SubRoute {
  Name: string;
  Route: string;
  Permission: string;
}

interface MenuOption {
  Name: string;
  Route: string;
  Group: string;
  Permission: string;
  SubRoutes: SubRoute[];
}

@Component({
  selector: 'app-header',
  imports: [],
  templateUrl: './header.html',
  styleUrl: './header.css',
})
export class Header {
  currentUser!: UserSessionInfoDto;
  currentPath: string = '';
  currentGroup: string = '';
  private userPermissions: Set<string> = new Set();

  menuOptions: MenuOption[] = [
    {
      Name: 'Members',
      Route: 'dashboard/overview',
      Group: 'overview',
      Permission: 'Users.View',
      SubRoutes: [],
    },
    {
      Name: 'Transactions',
      Route: '',
      Group: 'transactions',
      Permission: 'Transactions.View',
      SubRoutes: [
        { Name: 'All Transactions', Route: 'dashboard/transactions', Permission: 'Transactions.View' },
        { Name: 'Statistics', Route: 'dashboard/transactions/statistics', Permission: 'Transactions.View' },
        { Name: 'Categorized', Route: 'dashboard/transactions/categorized', Permission: 'Transactions.View' },
      ],
    },
    {
      Name: 'Lenders',
      Route: '',
      Group: 'lenders',
      Permission: 'Lenders.View',
      SubRoutes: [
        { Name: 'All Lenders', Route: 'dashboard/lenders', Permission: 'Lenders.View' },
      ],
    },
    {
      Name: 'Applications',
      Route: '',
      Group: 'credit-applications',
      Permission: 'CreditApplications.View',
      SubRoutes: [
        { Name: 'All Applications', Route: 'dashboard/credit-applications', Permission: 'CreditApplications.View' },
        { Name: 'My Applications', Route: 'dashboard/credit-applications/my', Permission: 'CreditApplications.View' },
        { Name: 'Apply for Credit', Route: 'dashboard/credit-applications/apply', Permission: 'CreditApplications.Create' },
      ],
    },
    {
      Name: 'Consent',
      Route: 'dashboard/consent',
      Group: 'consent',
      Permission: 'Consent.View',
      SubRoutes: [],
    },
  ];

  settingsMenu: MenuOption = {
    Name: 'Settings',
    Route: '',
    Group: 'settings',
    Permission: '',
    SubRoutes: [
      { Name: 'Member Management', Route: 'dashboard/users', Permission: 'Users.View' },
      { Name: 'Bulk Import', Route: 'dashboard/transactions/bulk-import', Permission: 'Transactions.Create' },
      { Name: 'Currencies', Route: 'dashboard/settings/currencies', Permission: 'Currencies.View' },
      { Name: 'Providers', Route: 'dashboard/settings/providers', Permission: 'Providers.View' },
      { Name: 'Audit Log', Route: 'dashboard/audit-log', Permission: 'AuditLogs.View' },
    ],
  };

  private routerSubscription?: Subscription;
  private router = inject(Router);
  private toast = inject(ToastService);

  ngOnInit(): void {
    this.updateCurrentPath();

    // Subscribe to route changes to update active states
    this.routerSubscription = this.router.events.pipe(
      filter(event => event instanceof NavigationEnd)
    ).subscribe(() => {
      this.updateCurrentPath();
    });

    var u = UserSessionInfoDto.RetrieveData();
    if (u) {
      this.currentUser = u;
      this.parsePermissions();
    }
  }

  private parsePermissions(): void {
    if (this.currentUser?.Permissions) {
      this.userPermissions = new Set(
        this.currentUser.Permissions.split(',').map((p) => p.trim())
      );
    }
  }

  hasPermission(permission: string): boolean {
    if (!permission) return true;
    return this.userPermissions.has(permission);
  }

  getVisibleSubRoutes(subRoutes: SubRoute[]): SubRoute[] {
    return subRoutes.filter((sub) => this.hasPermission(sub.Permission));
  }

  isMenuVisible(menu: MenuOption): boolean {
    if (menu.Permission && !this.hasPermission(menu.Permission)) {
      return false;
    }
    if (menu.SubRoutes.length > 0) {
      return this.getVisibleSubRoutes(menu.SubRoutes).length > 0;
    }
    return true;
  }

  ngOnDestroy(): void {
    this.routerSubscription?.unsubscribe();
  }

  private updateCurrentPath(): void {
    const url = this.router.url;
    this.currentPath = url.replace('/', '');

    // Extract group from URL (e.g., 'properties/list' -> 'properties')
    const segments = this.currentPath.split('/');
    this.currentGroup = segments.length > 0 ? segments[0] : '';
  }

  isGroupActive(group: string): boolean {
    if (this.currentGroup === group) return true;
    const menu = this.menuOptions.find((m) => m.Group === group) || (group === 'settings' ? this.settingsMenu : null);
    if (menu && menu.SubRoutes.length > 0) {
      return menu.SubRoutes.some((sub) => this.currentPath.startsWith(sub.Route.split('/')[0]));
    }
    return false;
  }

  logout() {
    UserSessionInfoDto.ClearData();
    this.toast.success("Successfully logged out!");
    this.router.navigate(["/login"]);
  }
}
