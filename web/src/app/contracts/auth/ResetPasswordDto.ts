export interface ResetPasswordDto {
    Token: string;
    NewPassword: string;
    ConfirmPassword: string;
}