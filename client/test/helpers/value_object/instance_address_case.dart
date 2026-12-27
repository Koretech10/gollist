/// Une adresse tapée et l’origine attendue.
class InstanceAddressCase {
  const InstanceAddressCase({
    required this.description,
    required this.address,
    required this.expectedUrl,
  });

  final String description;
  final String address;
  final String expectedUrl;
}
