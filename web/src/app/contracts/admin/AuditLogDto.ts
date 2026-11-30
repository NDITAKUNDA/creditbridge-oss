import { UserDto } from '../users/UserDto';

export interface AuditLogDto {
    Id: number;
    UserId: number | null;
    Action: string;
    EntityType: string;
    EntityId: number | null;
    Details: string | null;
    IpAddress: string | null;
    Timestamp: string;
    User: UserDto | null;
}
