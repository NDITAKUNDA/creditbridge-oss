export interface ProviderDto {
    Id: number;
    Name: string;
    Type: string;
    Country: string;
    SmsPattern: string | null;
    TransactionCodePattern: string | null;
    Icon: string | null;
    Color: string;
    IsActive: boolean;
    CreatedDate: string;
    UpdatedAt: string;
}
