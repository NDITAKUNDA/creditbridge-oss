using Microsoft.EntityFrameworkCore;
using creditbridgebackend.DataContracts;

namespace creditbridgebackend.Models.Repository
{
    public class CrudRepository<T> : ICrudRepository<T> where T : class
    {
        private readonly dbContext _context;

        public CrudRepository(dbContext context) => _context = context;

        public virtual async Task<T> Add(T item)
        {
            _context.Set<T>().Add(item);
            await _context.SaveChangesAsync();
            return item;
        }

        public virtual async Task Delete<TKey>(TKey id)
        {
            var dbItem = await _context.Set<T>().FindAsync(id);
            if (dbItem != null)
            {
                _context.Set<T>().Remove(dbItem);
                await _context.SaveChangesAsync();
            }
        }

        public virtual PageableDbSet<T> Find(Pagination pagination) => new PageableDbSet<T>(_context.Set<T>(), pagination.Page, pagination.Size);

        public virtual async Task<T> Find<TKey>(TKey id) => await _context.Set<T>().FindAsync(id);

        public virtual async Task<List<T>> GetAll()
        {
            return await _context.Set<T>().ToListAsync();
        }

        public virtual async Task<bool> Update<TKey>(TKey id, T item)
        {
            var dbItem = await _context.Set<T>().FindAsync(id);
            if (dbItem == null) throw new System.Exception("Could not find requested item");
            var props = item.GetType().GetProperties();
            foreach (var prop in props)
            {
                object propValue = prop.GetValue(item);
                if (propValue != null && propValue.GetType().IsPrimitive())
                    prop.SetValue(dbItem, propValue);
            }
            await _context.SaveChangesAsync();
            return true;
        }
    }
}
