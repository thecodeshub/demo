/// Postal address associated with a [Customer] or [CustomerCompany].
class CustomerAddress {
  const CustomerAddress({
    required this.street,
    required this.city,
    required this.state,
    required this.stateCode,
    required this.postalCode,
    required this.country,
  });

  final String street;
  final String city;
  final String state;
  final String stateCode;
  final String postalCode;
  final String country;

  factory CustomerAddress.fromJson(Map<String, dynamic>? json) {
    if (json == null) {
      return const CustomerAddress(
        street: '',
        city: '',
        state: '',
        stateCode: '',
        postalCode: '',
        country: '',
      );
    }
    return CustomerAddress(
      street: json['address'] as String? ?? '',
      city: json['city'] as String? ?? '',
      state: json['state'] as String? ?? '',
      stateCode: json['stateCode'] as String? ?? '',
      postalCode: json['postalCode'] as String? ?? '',
      country: json['country'] as String? ?? '',
    );
  }

  Map<String, dynamic> toJson() => {
        'address': street,
        'city': city,
        'state': state,
        'stateCode': stateCode,
        'postalCode': postalCode,
        'country': country,
      };

  /// Multi-line or single-line readable address omitting empty segments.
  String get formatted {
    final cityStateZip = [
      if (city.isNotEmpty) city,
      if (stateCode.isNotEmpty)
        stateCode
      else if (state.isNotEmpty)
        state,
    ].join(', ');

    final secondLine = [
      if (cityStateZip.isNotEmpty) cityStateZip,
      if (postalCode.isNotEmpty) postalCode,
    ].join(' ');

    final parts = [
      if (street.isNotEmpty) street,
      if (secondLine.isNotEmpty) secondLine,
      if (country.isNotEmpty) country,
    ];
    return parts.isEmpty ? 'Not provided' : parts.join('\n');
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CustomerAddress &&
          other.street == street &&
          other.city == city &&
          other.state == state &&
          other.stateCode == stateCode &&
          other.postalCode == postalCode &&
          other.country == country;

  @override
  int get hashCode =>
      Object.hash(street, city, state, stateCode, postalCode, country);
}

/// Employment / company information for a [Customer].
class CustomerCompany {
  const CustomerCompany({
    required this.name,
    required this.title,
    required this.department,
  });

  final String name;
  final String title;
  final String department;

  factory CustomerCompany.fromJson(Map<String, dynamic>? json) {
    if (json == null) {
      return const CustomerCompany(name: '', title: '', department: '');
    }
    return CustomerCompany(
      name: json['name'] as String? ?? '',
      title: json['title'] as String? ?? '',
      department: json['department'] as String? ?? '',
    );
  }

  Map<String, dynamic> toJson() => {
        'name': name,
        'title': title,
        'department': department,
      };

  String get displayName => name.isEmpty ? 'No company listed' : name;

  String get displayTitle => title.isEmpty ? 'Not provided' : title;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CustomerCompany &&
          other.name == name &&
          other.title == title &&
          other.department == department;

  @override
  int get hashCode => Object.hash(name, title, department);
}

/// Customer entity mapped from the DummyJSON Users API.
class Customer {
  const Customer({
    required this.id,
    required this.firstName,
    required this.lastName,
    required this.email,
    required this.phone,
    required this.imageUrl,
    required this.address,
    required this.company,
    this.role = '',
    this.username = '',
  });

  final int id;
  final String firstName;
  final String lastName;
  final String email;
  final String phone;
  final String imageUrl;
  final CustomerAddress address;
  final CustomerCompany company;
  final String role;
  final String username;

  String get fullName {
    final name = '$firstName $lastName'.trim();
    return name.isEmpty ? 'Unknown Customer' : name;
  }

  String get initials {
    final first = firstName.isNotEmpty ? firstName[0] : '';
    final last = lastName.isNotEmpty ? lastName[0] : '';
    final combined = '$first$last'.toUpperCase();
    return combined.isEmpty ? '?' : combined;
  }

  factory Customer.fromJson(Map<String, dynamic> json) {
    return Customer(
      id: (json['id'] as num?)?.toInt() ?? 0,
      firstName: json['firstName'] as String? ?? '',
      lastName: json['lastName'] as String? ?? '',
      email: json['email'] as String? ?? '',
      phone: json['phone'] as String? ?? '',
      imageUrl: json['image'] as String? ?? '',
      address: CustomerAddress.fromJson(
        json['address'] as Map<String, dynamic>?,
      ),
      company: CustomerCompany.fromJson(
        json['company'] as Map<String, dynamic>?,
      ),
      role: json['role'] as String? ?? '',
      username: json['username'] as String? ?? '',
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'firstName': firstName,
        'lastName': lastName,
        'email': email,
        'phone': phone,
        'image': imageUrl,
        'address': address.toJson(),
        'company': company.toJson(),
        'role': role,
        'username': username,
      };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Customer &&
          other.id == id &&
          other.firstName == firstName &&
          other.lastName == lastName &&
          other.email == email &&
          other.phone == phone &&
          other.imageUrl == imageUrl &&
          other.address == address &&
          other.company == company &&
          other.role == role &&
          other.username == username;

  @override
  int get hashCode => Object.hash(
        id,
        firstName,
        lastName,
        email,
        phone,
        imageUrl,
        address,
        company,
        role,
        username,
      );
}

