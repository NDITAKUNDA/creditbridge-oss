export interface ManipulateTransactionDto {
    Id?: number;
    ProviderId: number;
    Amount: number;
    CurrencyId: number;
    Date: string;
    ReceiverName: string | null;
    ReceiverPhone: string | null;
    ReferenceNumber: string | null;
    AccountNumber: string | null;
    Balance: number;
    Type: number;
    Category: number;
    MerchantCategoryCode: number;
    Direction: number;
    IsRecurring: boolean;
    Latitude: number | null;
    Longitude: number | null;
    ExternalTransactionId: string | null;
    MerchantName: string | null;
    RawMessage: string | null;
}
