export interface ManipulateProviderDto {
    Id?: number;
    Name: string;
    Type: number;
    Country: string;
    SmsPattern: string | null;
    TransactionCodePattern: string | null;
    Icon: string | null;
    Color: string;
    IsActive: boolean;
}
