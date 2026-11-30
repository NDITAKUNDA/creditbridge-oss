namespace creditbridgebackend.DataContracts
{
    public class PageableDbSet<T>
    {
        public PageableDbSet(IEnumerable<T> list, int? page = null, int? pageSize = null)
        {
            _list = list;
            _page = page;
            _pageSize = pageSize;
        }

        private IEnumerable<T> _list;

        public IEnumerable<T> Items
        {
            get
            {
                if (_list == null) return null;
                return _list.Skip((Page - 1) * PageSize).Take(PageSize);
            }
        }

        private int? _page;

        public int Page
        {
            get
            {
                if (!_page.HasValue)
                {
                    return 1;
                }
                else
                {
                    return _page.Value;
                }
            }
        }

        private int? _pageSize;

        public int PageSize
        {
            get
            {
                if (!_pageSize.HasValue)
                {
                    return _list == null ? 0 : _list.Count();
                }
                else
                {
                    return _pageSize.Value;
                }
            }
        }

        public int TotalItemCount
        {
            get
            {
                return _list == null ? 0 : _list.Count();
            }
        }
    }
}
