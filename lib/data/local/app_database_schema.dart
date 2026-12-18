/// Authoritative SQLite schema definitions.
class AppDatabaseSchema {
  AppDatabaseSchema._();

  static const int version = 1;

  static const String tableWeblinks = 'weblinks';
  static const String tableCollections = 'collections';
  static const String tableTags = 'tags';
  static const String tableCollectionWeblinks = 'collection_weblinks';
  static const String tableWeblinkTags = 'weblink_tags';
  static const String tableTrash = 'trash';
  static const String tableDomainParamRules = 'domain_param_rules';
  static const String tableDomainAliases = 'domain_aliases';
  static const String tableDomainGroups = 'domain_groups';
  static const String tableDomainGroupMembers = 'domain_group_members';

  static const String idxWeblinksDomain = 'idx_weblinks_domain';
  static const String idxWeblinksDomainLower = 'idx_weblinks_domain_lower';
  static const String idxWeblinksUrl = 'idx_weblinks_url';
  static const String idxWeblinksCategory = 'idx_weblinks_category';
  static const String idxWeblinksStarred = 'idx_weblinks_starred';
  static const String idxWeblinksQueue = 'idx_weblinks_queue';
  static const String idxWeblinksCreatedAt = 'idx_weblinks_created_at';
  static const String idxWeblinksUpdatedAt = 'idx_weblinks_updated_at';
  static const String idxCollectionWeblinksWeblink =
      'idx_collection_weblinks_weblink';
  static const String idxWeblinkTagsTag = 'idx_weblink_tags_tag';
  static const String idxDomainGroupMembersDomain =
      'idx_domain_group_members_domain';

  static const List<String> createCoreTableStatements = [
    '''
      CREATE TABLE weblinks (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      title TEXT NOT NULL,
      url TEXT NOT NULL,
      domain TEXT,
      description TEXT,
      notes TEXT,
      category TEXT NOT NULL DEFAULT 'unsorted',
      is_starred INTEGER NOT NULL DEFAULT 0,
      in_queue INTEGER NOT NULL DEFAULT 0,
      created_at TEXT,
      updated_at TEXT
      );
    ''',
    '''
      CREATE TABLE collections (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      title TEXT NOT NULL
      );
    ''',
    '''
      CREATE TABLE tags (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      name TEXT UNIQUE NOT NULL COLLATE NOCASE
      );
    ''',
    '''
      CREATE TABLE collection_weblinks (
      collection_id INTEGER NOT NULL REFERENCES collections(id) ON DELETE CASCADE,
      weblink_id INTEGER NOT NULL REFERENCES weblinks(id) ON DELETE CASCADE,
      sort_order INTEGER NOT NULL DEFAULT 0,
      PRIMARY KEY (collection_id, weblink_id)
      );
    ''',
    '''
      CREATE TABLE weblink_tags (
      weblink_id INTEGER NOT NULL REFERENCES weblinks(id) ON DELETE CASCADE,
      tag_id INTEGER NOT NULL REFERENCES tags(id) ON DELETE CASCADE,
      PRIMARY KEY (weblink_id, tag_id)
      );
    ''',
    '''
      CREATE TABLE trash (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      entity_type TEXT NOT NULL CHECK (entity_type IN ('weblink', 'collection')),
      entity_id INTEGER NOT NULL,
      deleted_at TEXT NOT NULL,
      UNIQUE (entity_type, entity_id)
      );
    ''',
    '''
      CREATE TABLE domain_param_rules (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      domain TEXT NOT NULL COLLATE NOCASE,
      param_name TEXT NOT NULL COLLATE NOCASE,
      action TEXT NOT NULL,
      UNIQUE (domain, param_name)
      );
    ''',
  ];

  static const List<String> createDomainTableStatements = [
    '''
      CREATE TABLE IF NOT EXISTS domain_aliases (
      alias_domain TEXT PRIMARY KEY COLLATE NOCASE,
      canonical_domain TEXT NOT NULL
      );
    ''',
    '''
      CREATE TABLE IF NOT EXISTS domain_groups (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      name TEXT UNIQUE NOT NULL COLLATE NOCASE
      );
    ''',
    '''
      CREATE TABLE IF NOT EXISTS domain_group_members (
      group_id INTEGER NOT NULL REFERENCES domain_groups(id) ON DELETE CASCADE,
      domain TEXT NOT NULL COLLATE NOCASE,
      PRIMARY KEY (group_id, domain)
      );
    ''',
  ];

  static const List<String> createIndexStatements = [
    'CREATE INDEX idx_weblinks_domain ON weblinks(domain);',
    'CREATE INDEX idx_weblinks_domain_lower ON weblinks(LOWER(domain));',
    'CREATE INDEX idx_weblinks_url ON weblinks(url);',
    'CREATE INDEX idx_weblinks_category ON weblinks(category);',
    'CREATE INDEX idx_weblinks_starred ON weblinks(is_starred) WHERE is_starred = 1;',
    'CREATE INDEX idx_weblinks_queue ON weblinks(in_queue) WHERE in_queue = 1;',
    'CREATE INDEX idx_weblinks_created_at ON weblinks(created_at);',
    'CREATE INDEX idx_weblinks_updated_at ON weblinks(updated_at);',
    'CREATE INDEX idx_collection_weblinks_weblink ON collection_weblinks(weblink_id);',
    'CREATE INDEX idx_weblink_tags_tag ON weblink_tags(tag_id);',
    'CREATE INDEX idx_domain_group_members_domain ON domain_group_members(domain);',
  ];

  static const String createWeblinksAuTriggerSql =
      'CREATE TRIGGER IF NOT EXISTS weblinks_au AFTER UPDATE OF title, url, domain, description, notes, category ON weblinks BEGIN INSERT INTO weblinks_fts(weblinks_fts, rowid, title, url, domain, description, notes, category) VALUES(\'delete\', old.id, old.title, old.url, old.domain, old.description, old.notes, old.category); INSERT INTO weblinks_fts(rowid, title, url, domain, description, notes, category) VALUES (new.id, new.title, new.url, new.domain, new.description, new.notes, new.category); END;';

  static const List<String> createFtsStatements = [
    'CREATE VIRTUAL TABLE IF NOT EXISTS weblinks_fts USING fts5(title, url, domain, description, notes, category, content=\'weblinks\', content_rowid=\'id\');',
    'CREATE TRIGGER IF NOT EXISTS weblinks_ai AFTER INSERT ON weblinks BEGIN INSERT INTO weblinks_fts(rowid, title, url, domain, description, notes, category) VALUES (new.id, new.title, new.url, new.domain, new.description, new.notes, new.category); END;',
    'CREATE TRIGGER IF NOT EXISTS weblinks_ad AFTER DELETE ON weblinks BEGIN INSERT INTO weblinks_fts(weblinks_fts, rowid, title, url, domain, description, notes, category) VALUES(\'delete\', old.id, old.title, old.url, old.domain, old.description, old.notes, old.category); END;',
    createWeblinksAuTriggerSql,
    'INSERT INTO weblinks_fts(weblinks_fts) VALUES(\'rebuild\');',
  ];
}
