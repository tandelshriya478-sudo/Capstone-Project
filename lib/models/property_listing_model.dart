import '../../core/constants/app_constants.dart';

class PropertyListingModel {
  final String id;
  final String flatNumber;
  final String wing;
  final String title;
  final ListingType type;
  final String bhk;
  final int areaSqFt;
  final String priceDisplay;
  final String furnishing;
  final String ownerName;
  final String contactPhone;
  final String description;
  final bool isApproved;
  final bool isAvailable;
  final DateTime postedAt;

  const PropertyListingModel({
    required this.id,
    required this.flatNumber,
    required this.wing,
    required this.title,
    required this.type,
    required this.bhk,
    required this.areaSqFt,
    required this.priceDisplay,
    required this.furnishing,
    required this.ownerName,
    required this.contactPhone,
    required this.description,
    this.isApproved = true,
    this.isAvailable = true,
    required this.postedAt,
  });

  PropertyListingModel copyWith({
    ListingType? type,
    String? priceDisplay,
    String? furnishing,
    String? description,
    bool? isApproved,
    bool? isAvailable,
  }) {
    return PropertyListingModel(
      id: id,
      flatNumber: flatNumber,
      wing: wing,
      title: title,
      type: type ?? this.type,
      bhk: bhk,
      areaSqFt: areaSqFt,
      priceDisplay: priceDisplay ?? this.priceDisplay,
      furnishing: furnishing ?? this.furnishing,
      ownerName: ownerName,
      contactPhone: contactPhone,
      description: description ?? this.description,
      isApproved: isApproved ?? this.isApproved,
      isAvailable: isAvailable ?? this.isAvailable,
      postedAt: postedAt,
    );
  }
}
