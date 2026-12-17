class RidePartyInvite {
  const RidePartyInvite({
    required this.id,
    required this.heading,
    required this.description,
    required this.type,
    required this.status,
    required this.createdAt,
    required this.senderName,
    required this.senderRiderId,
    required this.recipientName,
    required this.recipientRiderId,
    required this.partyId,
    required this.party,
    required this.ride,
  });

  final String id;
  final String heading;
  final String description;
  final String type;
  final String status;
  final DateTime? createdAt;
  final String senderName;
  final String senderRiderId;
  final String recipientName;
  final String recipientRiderId;
  final String partyId;
  final Map<String, dynamic>? party;
  final RideInviteDetails? ride;

  bool get isParty => type.toLowerCase() == 'party';

  factory RidePartyInvite.fromJson(Map<String, dynamic> json) {
    final party = json['party'];
    final ride = json['ride'];
    return RidePartyInvite(
      id: json['id']?.toString() ?? '',
      heading: json['heading']?.toString() ?? 'Ride invitation',
      description: json['description']?.toString() ?? '',
      type: json['type']?.toString() ?? 'ride',
      status: json['status']?.toString() ?? 'pending',
      createdAt: DateTime.tryParse(json['created_at']?.toString() ?? ''),
      senderName: json['sender_name']?.toString() ?? 'A rider',
      senderRiderId: json['sender_rider_id']?.toString() ?? '',
      recipientName: json['recipient_name']?.toString() ?? 'Rider',
      recipientRiderId: json['recipient_rider_id']?.toString() ?? '',
      partyId: json['party_id']?.toString() ?? '',
      party: party is Map ? Map<String, dynamic>.from(party) : null,
      ride: ride is Map
          ? RideInviteDetails.fromJson(Map<String, dynamic>.from(ride))
          : null,
    );
  }
}

class RideInviteDetails {
  const RideInviteDetails({
    required this.date,
    required this.startTime,
    required this.totalKm,
    required this.startPlace,
    required this.destination,
  });

  final DateTime? date;
  final String startTime;
  final double? totalKm;
  final String startPlace;
  final String destination;

  factory RideInviteDetails.fromJson(Map<String, dynamic> json) =>
      RideInviteDetails(
        date: DateTime.tryParse(json['date']?.toString() ?? ''),
        startTime: json['start_time']?.toString() ?? '',
        totalKm: double.tryParse(json['total_km']?.toString() ?? ''),
        startPlace: json['start_place']?.toString() ?? '',
        destination: json['destination']?.toString() ?? '',
      );
}

class InviteCounts {
  const InviteCounts({
    this.all = 0,
    this.pending = 0,
    this.rides = 0,
    this.parties = 0,
  });
  final int all;
  final int pending;
  final int rides;
  final int parties;

  factory InviteCounts.fromJson(dynamic value, {int fallback = 0}) {
    if (value is! Map) return InviteCounts(all: fallback);
    int count(String key, int defaultValue) =>
        int.tryParse(value[key]?.toString() ?? '') ?? defaultValue;
    return InviteCounts(
      all: count('all_count', count('pending_count', fallback)),
      pending: count('pending_count', fallback),
      rides: count('ride_count', 0),
      parties: count('party_count', 0),
    );
  }
}
