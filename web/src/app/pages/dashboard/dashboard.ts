import { Component, inject, OnInit } from '@angular/core';
import { NavigationEnd, Router, RouterOutlet } from '@angular/router';
import { AuthService } from '../../services/auth-service';
import { UserSessionInfoDto } from '../../contracts/auth/UserSessionInfoDto';
import { Footer } from "../../shared/footer/footer";
import { Header } from "../../shared/header/header";


@Component({
  selector: 'app-dashboard',
  imports: [Footer, Header, RouterOutlet],
  templateUrl: './dashboard.html',
  styleUrl: './dashboard.css',
})
export class Dashboard {
  public router = inject(Router);
  private authService = inject(AuthService);

  constructor() {
    this.router.events.subscribe((evt: any) => {
      if (evt instanceof NavigationEnd) {
        setTimeout(() => {
          this.checkLoggedIn();
        }, 1000);
      }
    });
  }

  ngOnInit(): void {
    const currentUrl = this.router.url;
    if (currentUrl === '/' || currentUrl === '') {
      this.router.navigate(['/dashboard']);
    }
  }

  isLoggedIn = true;
  isCollapsed: boolean = true;

  private ignoreRoutes: string[] = [
    "/login",
    "/forgot-password",
    "/recover-account",
    "/change-password",
    "/signup",
  ];

  checkLoggedIn() {
    var u = UserSessionInfoDto.RetrieveData();
    if (u) {
      this.authService.getCurrentUser().then(
        (person) => {
          this.isLoggedIn = person ? true : false;
        },
        (e) => this.noUser()
      );
    }
    else {
      this.noUser();
    }
  }

  noUser() {
    var thisRoute = this.router.url;
    this.isLoggedIn = false;
    UserSessionInfoDto.ClearData();

    if (!this.ignoreRoutes.find((a) => a.length > 2 && thisRoute.startsWith(a))) {
      this.router.navigate(["/login"]);
    }
  }
}
