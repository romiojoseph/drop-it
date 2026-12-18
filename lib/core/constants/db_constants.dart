/// Database table names, column names, and configuration constants.
class DbConstants {
  DbConstants._();

  static const int schemaVersion = 1;
  static const String dbFileName = 'dropit.db';
  static const String backupSuffix = '.bak';

  // Table names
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

  // Trash entity types
  static const String entityWeblink = 'weblink';
  static const String entityCollection = 'collection';
  static const String entityTag = 'tag';

  // Fallback labels and parameter rule actions
  static const String unknownTitle = 'Unknown';
  static const String paramActionKeep = 'keep';
  static const String paramActionStrip = 'strip';
}
