export interface ManipulateLenderDto {
    Id?: number;
    Name: string;
    RegistrationNumber: string;
    ContactEmail: string;
    ContactPhone: string | null;
    Address: string | null;
    IsVerified: boolean;
    IsActive: boolean;
}
