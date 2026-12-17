class PartyMember {
  const PartyMember({
    required this.name,
    required this.riderId,
    required this.status,
    required this.role,
  });

  final String name;
  final String riderId;
  final String status;
  final String role;

  bool get isLeader => role.toLowerCase() == 'leader';
  bool get isAccepted => status.toLowerCase() == 'accepted';

  factory PartyMember.fromJson(Map<String, dynamic> json) => PartyMember(
    name: json['name']?.toString() ?? 'Rider',
    riderId: json['rider_id']?.toString() ?? '',
    status: json['status']?.toString() ?? 'pending',
    role: json['role']?.toString() ?? 'member',
  );
}

class Party {
  const Party({
    required this.id,
    required this.code,
    required this.name,
    required this.homeRegion,
    required this.createdBy,
    required this.members,
  });

  final String id;
  final String code;
  final String name;
  final String homeRegion;
  final String createdBy;
  final List<PartyMember> members;

  int get acceptedCount => members.where((member) => member.isAccepted).length;

  factory Party.fromJson(Map<String, dynamic> json) => Party(
    id: json['id']?.toString() ?? '',
    code: json['code']?.toString() ?? '',
    name: json['name']?.toString() ?? 'Riding Party',
    homeRegion: json['home_region']?.toString() ?? '',
    createdBy: json['created_by']?.toString() ?? '',
    members: (json['members'] as List? ?? const [])
        .whereType<Map>()
        .map((item) => PartyMember.fromJson(Map<String, dynamic>.from(item)))
        .toList(),
  );
}
