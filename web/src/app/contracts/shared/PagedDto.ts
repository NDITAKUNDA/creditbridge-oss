export interface PagedDto<T> {
    Page: number;
    PageSize: number;
    TotalRecords: number;
    TotalPages: number;
    Data: T[];
}
