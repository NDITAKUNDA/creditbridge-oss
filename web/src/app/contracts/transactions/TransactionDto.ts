import { UserDto } from '../users/UserDto';
import { CurrencyDto } from '../currencies/CurrencyDto';
import { ProviderDto } from '../providers/ProviderDto';

export interface TransactionDto {
    Id: number;
    UserId: number;
    ProviderId: number;
    Amount: number;
    CurrencyId: number;
    Date: string;
    ReceiverName: string | null;
    ReceiverPhone: string | null;
    ReferenceNumber: string | null;
    AccountNumber: string | null;
    Balance: number;
    Type: string;
    Category: string;
    MerchantCategoryCode: string;
    Direction: string;
    IsRecurring: boolean;
    Latitude: number | null;
    Longitude: number | null;
    ExternalTransactionId: string | null;
    MerchantName: string | null;
    RawMessage: string | null;
    User: UserDto | null;
    Currency: CurrencyDto | null;
    Provider: ProviderDto | null;
}
