class ContactPerson {
  final String role;
  final String name;
  final String phone;
  final String? description;
  final String photoUrl;

  const ContactPerson({
    required this.role,
    required this.name,
    required this.phone,
    this.description,
    this.photoUrl = '',
  });
}

class ServiceContact {
  final String id;
  final String title;
  final String detail;
  final String? phone;
  final String? note;

  const ServiceContact({
    required this.id,
    required this.title,
    required this.detail,
    this.phone,
    this.note,
  });
}

class Testimonial {
  final String author;
  final String role;
  final String quote;

  const Testimonial({
    required this.author,
    required this.role,
    required this.quote,
  });
}
