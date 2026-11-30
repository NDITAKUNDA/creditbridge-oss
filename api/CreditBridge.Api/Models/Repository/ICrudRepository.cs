using creditbridgebackend.DataContracts;

namespace creditbridgebackend.Models.Repository
{
    internal interface ICrudRepository<T> where T : class
    {
        PageableDbSet<T> Find(Pagination pagination);

        Task<T> Find<TKey>(TKey id);

        Task<T> Add(T item);

        Task<bool> Update<TKey>(TKey id, T item);

        Task Delete<TKey>(TKey id);
    }
}
