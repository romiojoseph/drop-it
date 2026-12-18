/// Input item for a bulk weblink insertion.
class BulkWeblinkInput {
  const BulkWeblinkInput({
    required this.url,
    required this.title,
    this.description,
  });

  final String url;
  final String title;
  final String? description;
}
