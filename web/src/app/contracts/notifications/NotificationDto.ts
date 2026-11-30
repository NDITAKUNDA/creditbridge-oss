export interface NotificationDto {
    Id: number;
    UserId: number;
    Type: string;
    Title: string;
    Message: string;
    IsRead: boolean;
    ReadAt: string | null;
    CreatedDate: string;
}
