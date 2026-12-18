/// Sort order options for weblinks.
enum WeblinkSort {
  newest('Newest First', 'w.created_at DESC, w.id DESC'),
  oldest('Oldest First', 'w.created_at ASC, w.id ASC'),
  recentlyUpdated('Recently Updated', 'w.updated_at DESC, w.id DESC'),
  titleAsc('Title A–Z', 'w.title COLLATE NOCASE ASC'),
  titleDesc('Title Z–A', 'w.title COLLATE NOCASE DESC'),
  domainAsc(
    'Domain A–Z',
    'w.domain COLLATE NOCASE ASC, w.title COLLATE NOCASE ASC',
  );

  const WeblinkSort(this.label, this.orderBySql);

  final String label;
  final String orderBySql;
}
