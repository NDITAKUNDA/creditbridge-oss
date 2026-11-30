import { UserDto } from '../users/UserDto';

export interface LenderUserDto {
    Id: number;
    LenderId: number;
    UserId: number;
    AssignedAt: string;
    IsActive: boolean;
    User: UserDto | null;
}
