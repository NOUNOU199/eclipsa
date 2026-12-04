// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'models.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$Coordinates {

 double get latitude; double get longitude;
/// Create a copy of Coordinates
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$CoordinatesCopyWith<Coordinates> get copyWith => _$CoordinatesCopyWithImpl<Coordinates>(this as Coordinates, _$identity);

  /// Serializes this Coordinates to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is Coordinates&&(identical(other.latitude, latitude) || other.latitude == latitude)&&(identical(other.longitude, longitude) || other.longitude == longitude));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,latitude,longitude);

@override
String toString() {
  return 'Coordinates(latitude: $latitude, longitude: $longitude)';
}


}

/// @nodoc
abstract mixin class $CoordinatesCopyWith<$Res>  {
  factory $CoordinatesCopyWith(Coordinates value, $Res Function(Coordinates) _then) = _$CoordinatesCopyWithImpl;
@useResult
$Res call({
 double latitude, double longitude
});




}
/// @nodoc
class _$CoordinatesCopyWithImpl<$Res>
    implements $CoordinatesCopyWith<$Res> {
  _$CoordinatesCopyWithImpl(this._self, this._then);

  final Coordinates _self;
  final $Res Function(Coordinates) _then;

/// Create a copy of Coordinates
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? latitude = null,Object? longitude = null,}) {
  return _then(_self.copyWith(
latitude: null == latitude ? _self.latitude : latitude // ignore: cast_nullable_to_non_nullable
as double,longitude: null == longitude ? _self.longitude : longitude // ignore: cast_nullable_to_non_nullable
as double,
  ));
}

}


/// Adds pattern-matching-related methods to [Coordinates].
extension CoordinatesPatterns on Coordinates {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _Coordinates value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _Coordinates() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _Coordinates value)  $default,){
final _that = this;
switch (_that) {
case _Coordinates():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _Coordinates value)?  $default,){
final _that = this;
switch (_that) {
case _Coordinates() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( double latitude,  double longitude)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _Coordinates() when $default != null:
return $default(_that.latitude,_that.longitude);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( double latitude,  double longitude)  $default,) {final _that = this;
switch (_that) {
case _Coordinates():
return $default(_that.latitude,_that.longitude);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( double latitude,  double longitude)?  $default,) {final _that = this;
switch (_that) {
case _Coordinates() when $default != null:
return $default(_that.latitude,_that.longitude);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _Coordinates extends Coordinates {
  const _Coordinates(this.latitude, this.longitude): super._();
  factory _Coordinates.fromJson(Map<String, dynamic> json) => _$CoordinatesFromJson(json);

@override final  double latitude;
@override final  double longitude;

/// Create a copy of Coordinates
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$CoordinatesCopyWith<_Coordinates> get copyWith => __$CoordinatesCopyWithImpl<_Coordinates>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$CoordinatesToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _Coordinates&&(identical(other.latitude, latitude) || other.latitude == latitude)&&(identical(other.longitude, longitude) || other.longitude == longitude));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,latitude,longitude);

@override
String toString() {
  return 'Coordinates(latitude: $latitude, longitude: $longitude)';
}


}

/// @nodoc
abstract mixin class _$CoordinatesCopyWith<$Res> implements $CoordinatesCopyWith<$Res> {
  factory _$CoordinatesCopyWith(_Coordinates value, $Res Function(_Coordinates) _then) = __$CoordinatesCopyWithImpl;
@override @useResult
$Res call({
 double latitude, double longitude
});




}
/// @nodoc
class __$CoordinatesCopyWithImpl<$Res>
    implements _$CoordinatesCopyWith<$Res> {
  __$CoordinatesCopyWithImpl(this._self, this._then);

  final _Coordinates _self;
  final $Res Function(_Coordinates) _then;

/// Create a copy of Coordinates
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? latitude = null,Object? longitude = null,}) {
  return _then(_Coordinates(
null == latitude ? _self.latitude : latitude // ignore: cast_nullable_to_non_nullable
as double,null == longitude ? _self.longitude : longitude // ignore: cast_nullable_to_non_nullable
as double,
  ));
}


}


/// @nodoc
mixin _$User {

 String get id; String get username;
/// Create a copy of User
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$UserCopyWith<User> get copyWith => _$UserCopyWithImpl<User>(this as User, _$identity);

  /// Serializes this User to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is User&&(identical(other.id, id) || other.id == id)&&(identical(other.username, username) || other.username == username));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,username);

@override
String toString() {
  return 'User(id: $id, username: $username)';
}


}

/// @nodoc
abstract mixin class $UserCopyWith<$Res>  {
  factory $UserCopyWith(User value, $Res Function(User) _then) = _$UserCopyWithImpl;
@useResult
$Res call({
 String id, String username
});




}
/// @nodoc
class _$UserCopyWithImpl<$Res>
    implements $UserCopyWith<$Res> {
  _$UserCopyWithImpl(this._self, this._then);

  final User _self;
  final $Res Function(User) _then;

/// Create a copy of User
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? username = null,}) {
  return _then(_self.copyWith(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,username: null == username ? _self.username : username // ignore: cast_nullable_to_non_nullable
as String,
  ));
}

}


/// Adds pattern-matching-related methods to [User].
extension UserPatterns on User {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _User value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _User() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _User value)  $default,){
final _that = this;
switch (_that) {
case _User():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _User value)?  $default,){
final _that = this;
switch (_that) {
case _User() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String username)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _User() when $default != null:
return $default(_that.id,_that.username);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String username)  $default,) {final _that = this;
switch (_that) {
case _User():
return $default(_that.id,_that.username);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String username)?  $default,) {final _that = this;
switch (_that) {
case _User() when $default != null:
return $default(_that.id,_that.username);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _User implements User {
  const _User({required this.id, required this.username});
  factory _User.fromJson(Map<String, dynamic> json) => _$UserFromJson(json);

@override final  String id;
@override final  String username;

/// Create a copy of User
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$UserCopyWith<_User> get copyWith => __$UserCopyWithImpl<_User>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$UserToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _User&&(identical(other.id, id) || other.id == id)&&(identical(other.username, username) || other.username == username));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,username);

@override
String toString() {
  return 'User(id: $id, username: $username)';
}


}

/// @nodoc
abstract mixin class _$UserCopyWith<$Res> implements $UserCopyWith<$Res> {
  factory _$UserCopyWith(_User value, $Res Function(_User) _then) = __$UserCopyWithImpl;
@override @useResult
$Res call({
 String id, String username
});




}
/// @nodoc
class __$UserCopyWithImpl<$Res>
    implements _$UserCopyWith<$Res> {
  __$UserCopyWithImpl(this._self, this._then);

  final _User _self;
  final $Res Function(_User) _then;

/// Create a copy of User
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? username = null,}) {
  return _then(_User(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,username: null == username ? _self.username : username // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}


/// @nodoc
mixin _$ObserverProfile {

 User get user; String get name; String get bio; String? get image; int get followers; int get following;
/// Create a copy of ObserverProfile
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ObserverProfileCopyWith<ObserverProfile> get copyWith => _$ObserverProfileCopyWithImpl<ObserverProfile>(this as ObserverProfile, _$identity);

  /// Serializes this ObserverProfile to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ObserverProfile&&(identical(other.user, user) || other.user == user)&&(identical(other.name, name) || other.name == name)&&(identical(other.bio, bio) || other.bio == bio)&&(identical(other.image, image) || other.image == image)&&(identical(other.followers, followers) || other.followers == followers)&&(identical(other.following, following) || other.following == following));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,user,name,bio,image,followers,following);

@override
String toString() {
  return 'ObserverProfile(user: $user, name: $name, bio: $bio, image: $image, followers: $followers, following: $following)';
}


}

/// @nodoc
abstract mixin class $ObserverProfileCopyWith<$Res>  {
  factory $ObserverProfileCopyWith(ObserverProfile value, $Res Function(ObserverProfile) _then) = _$ObserverProfileCopyWithImpl;
@useResult
$Res call({
 User user, String name, String bio, String? image, int followers, int following
});


$UserCopyWith<$Res> get user;

}
/// @nodoc
class _$ObserverProfileCopyWithImpl<$Res>
    implements $ObserverProfileCopyWith<$Res> {
  _$ObserverProfileCopyWithImpl(this._self, this._then);

  final ObserverProfile _self;
  final $Res Function(ObserverProfile) _then;

/// Create a copy of ObserverProfile
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? user = null,Object? name = null,Object? bio = null,Object? image = freezed,Object? followers = null,Object? following = null,}) {
  return _then(_self.copyWith(
user: null == user ? _self.user : user // ignore: cast_nullable_to_non_nullable
as User,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,bio: null == bio ? _self.bio : bio // ignore: cast_nullable_to_non_nullable
as String,image: freezed == image ? _self.image : image // ignore: cast_nullable_to_non_nullable
as String?,followers: null == followers ? _self.followers : followers // ignore: cast_nullable_to_non_nullable
as int,following: null == following ? _self.following : following // ignore: cast_nullable_to_non_nullable
as int,
  ));
}
/// Create a copy of ObserverProfile
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$UserCopyWith<$Res> get user {

  return $UserCopyWith<$Res>(_self.user, (value) {
    return _then(_self.copyWith(user: value));
  });
}
}


/// Adds pattern-matching-related methods to [ObserverProfile].
extension ObserverProfilePatterns on ObserverProfile {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _ObserverProfile value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _ObserverProfile() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _ObserverProfile value)  $default,){
final _that = this;
switch (_that) {
case _ObserverProfile():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _ObserverProfile value)?  $default,){
final _that = this;
switch (_that) {
case _ObserverProfile() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( User user,  String name,  String bio,  String? image,  int followers,  int following)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _ObserverProfile() when $default != null:
return $default(_that.user,_that.name,_that.bio,_that.image,_that.followers,_that.following);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( User user,  String name,  String bio,  String? image,  int followers,  int following)  $default,) {final _that = this;
switch (_that) {
case _ObserverProfile():
return $default(_that.user,_that.name,_that.bio,_that.image,_that.followers,_that.following);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( User user,  String name,  String bio,  String? image,  int followers,  int following)?  $default,) {final _that = this;
switch (_that) {
case _ObserverProfile() when $default != null:
return $default(_that.user,_that.name,_that.bio,_that.image,_that.followers,_that.following);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _ObserverProfile implements ObserverProfile {
  const _ObserverProfile({required this.user, required this.name, this.bio = '', this.image, this.followers = 0, this.following = 0});
  factory _ObserverProfile.fromJson(Map<String, dynamic> json) => _$ObserverProfileFromJson(json);

@override final  User user;
@override final  String name;
@override@JsonKey() final  String bio;
@override final  String? image;
@override@JsonKey() final  int followers;
@override@JsonKey() final  int following;

/// Create a copy of ObserverProfile
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$ObserverProfileCopyWith<_ObserverProfile> get copyWith => __$ObserverProfileCopyWithImpl<_ObserverProfile>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$ObserverProfileToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _ObserverProfile&&(identical(other.user, user) || other.user == user)&&(identical(other.name, name) || other.name == name)&&(identical(other.bio, bio) || other.bio == bio)&&(identical(other.image, image) || other.image == image)&&(identical(other.followers, followers) || other.followers == followers)&&(identical(other.following, following) || other.following == following));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,user,name,bio,image,followers,following);

@override
String toString() {
  return 'ObserverProfile(user: $user, name: $name, bio: $bio, image: $image, followers: $followers, following: $following)';
}


}

/// @nodoc
abstract mixin class _$ObserverProfileCopyWith<$Res> implements $ObserverProfileCopyWith<$Res> {
  factory _$ObserverProfileCopyWith(_ObserverProfile value, $Res Function(_ObserverProfile) _then) = __$ObserverProfileCopyWithImpl;
@override @useResult
$Res call({
 User user, String name, String bio, String? image, int followers, int following
});


@override $UserCopyWith<$Res> get user;

}
/// @nodoc
class __$ObserverProfileCopyWithImpl<$Res>
    implements _$ObserverProfileCopyWith<$Res> {
  __$ObserverProfileCopyWithImpl(this._self, this._then);

  final _ObserverProfile _self;
  final $Res Function(_ObserverProfile) _then;

/// Create a copy of ObserverProfile
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? user = null,Object? name = null,Object? bio = null,Object? image = freezed,Object? followers = null,Object? following = null,}) {
  return _then(_ObserverProfile(
user: null == user ? _self.user : user // ignore: cast_nullable_to_non_nullable
as User,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,bio: null == bio ? _self.bio : bio // ignore: cast_nullable_to_non_nullable
as String,image: freezed == image ? _self.image : image // ignore: cast_nullable_to_non_nullable
as String?,followers: null == followers ? _self.followers : followers // ignore: cast_nullable_to_non_nullable
as int,following: null == following ? _self.following : following // ignore: cast_nullable_to_non_nullable
as int,
  ));
}

/// Create a copy of ObserverProfile
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$UserCopyWith<$Res> get user {

  return $UserCopyWith<$Res>(_self.user, (value) {
    return _then(_self.copyWith(user: value));
  });
}
}


/// @nodoc
mixin _$Equipment {

 String get id; String get name; EquipmentKind get kind; bool get optional; String? get catalogId; Map<String, String> get specifications;
/// Create a copy of Equipment
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$EquipmentCopyWith<Equipment> get copyWith => _$EquipmentCopyWithImpl<Equipment>(this as Equipment, _$identity);

  /// Serializes this Equipment to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is Equipment&&(identical(other.id, id) || other.id == id)&&(identical(other.name, name) || other.name == name)&&(identical(other.kind, kind) || other.kind == kind)&&(identical(other.optional, optional) || other.optional == optional)&&(identical(other.catalogId, catalogId) || other.catalogId == catalogId)&&const DeepCollectionEquality().equals(other.specifications, specifications));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,name,kind,optional,catalogId,const DeepCollectionEquality().hash(specifications));

@override
String toString() {
  return 'Equipment(id: $id, name: $name, kind: $kind, optional: $optional, catalogId: $catalogId, specifications: $specifications)';
}


}

/// @nodoc
abstract mixin class $EquipmentCopyWith<$Res>  {
  factory $EquipmentCopyWith(Equipment value, $Res Function(Equipment) _then) = _$EquipmentCopyWithImpl;
@useResult
$Res call({
 String id, String name, EquipmentKind kind, bool optional, String? catalogId, Map<String, String> specifications
});




}
/// @nodoc
class _$EquipmentCopyWithImpl<$Res>
    implements $EquipmentCopyWith<$Res> {
  _$EquipmentCopyWithImpl(this._self, this._then);

  final Equipment _self;
  final $Res Function(Equipment) _then;

/// Create a copy of Equipment
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? name = null,Object? kind = null,Object? optional = null,Object? catalogId = freezed,Object? specifications = null,}) {
  return _then(_self.copyWith(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,kind: null == kind ? _self.kind : kind // ignore: cast_nullable_to_non_nullable
as EquipmentKind,optional: null == optional ? _self.optional : optional // ignore: cast_nullable_to_non_nullable
as bool,catalogId: freezed == catalogId ? _self.catalogId : catalogId // ignore: cast_nullable_to_non_nullable
as String?,specifications: null == specifications ? _self.specifications : specifications // ignore: cast_nullable_to_non_nullable
as Map<String, String>,
  ));
}

}


/// Adds pattern-matching-related methods to [Equipment].
extension EquipmentPatterns on Equipment {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _Equipment value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _Equipment() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _Equipment value)  $default,){
final _that = this;
switch (_that) {
case _Equipment():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _Equipment value)?  $default,){
final _that = this;
switch (_that) {
case _Equipment() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String name,  EquipmentKind kind,  bool optional,  String? catalogId,  Map<String, String> specifications)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _Equipment() when $default != null:
return $default(_that.id,_that.name,_that.kind,_that.optional,_that.catalogId,_that.specifications);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String name,  EquipmentKind kind,  bool optional,  String? catalogId,  Map<String, String> specifications)  $default,) {final _that = this;
switch (_that) {
case _Equipment():
return $default(_that.id,_that.name,_that.kind,_that.optional,_that.catalogId,_that.specifications);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String name,  EquipmentKind kind,  bool optional,  String? catalogId,  Map<String, String> specifications)?  $default,) {final _that = this;
switch (_that) {
case _Equipment() when $default != null:
return $default(_that.id,_that.name,_that.kind,_that.optional,_that.catalogId,_that.specifications);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _Equipment implements Equipment {
  const _Equipment({required this.id, required this.name, required this.kind, this.optional = false, this.catalogId, final  Map<String, String> specifications = const {}}): _specifications = specifications;
  factory _Equipment.fromJson(Map<String, dynamic> json) => _$EquipmentFromJson(json);

@override final  String id;
@override final  String name;
@override final  EquipmentKind kind;
@override@JsonKey() final  bool optional;
@override final  String? catalogId;
 final  Map<String, String> _specifications;
@override@JsonKey() Map<String, String> get specifications {
  if (_specifications is EqualUnmodifiableMapView) return _specifications;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableMapView(_specifications);
}


/// Create a copy of Equipment
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$EquipmentCopyWith<_Equipment> get copyWith => __$EquipmentCopyWithImpl<_Equipment>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$EquipmentToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _Equipment&&(identical(other.id, id) || other.id == id)&&(identical(other.name, name) || other.name == name)&&(identical(other.kind, kind) || other.kind == kind)&&(identical(other.optional, optional) || other.optional == optional)&&(identical(other.catalogId, catalogId) || other.catalogId == catalogId)&&const DeepCollectionEquality().equals(other._specifications, _specifications));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,name,kind,optional,catalogId,const DeepCollectionEquality().hash(_specifications));

@override
String toString() {
  return 'Equipment(id: $id, name: $name, kind: $kind, optional: $optional, catalogId: $catalogId, specifications: $specifications)';
}


}

/// @nodoc
abstract mixin class _$EquipmentCopyWith<$Res> implements $EquipmentCopyWith<$Res> {
  factory _$EquipmentCopyWith(_Equipment value, $Res Function(_Equipment) _then) = __$EquipmentCopyWithImpl;
@override @useResult
$Res call({
 String id, String name, EquipmentKind kind, bool optional, String? catalogId, Map<String, String> specifications
});




}
/// @nodoc
class __$EquipmentCopyWithImpl<$Res>
    implements _$EquipmentCopyWith<$Res> {
  __$EquipmentCopyWithImpl(this._self, this._then);

  final _Equipment _self;
  final $Res Function(_Equipment) _then;

/// Create a copy of Equipment
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? name = null,Object? kind = null,Object? optional = null,Object? catalogId = freezed,Object? specifications = null,}) {
  return _then(_Equipment(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,kind: null == kind ? _self.kind : kind // ignore: cast_nullable_to_non_nullable
as EquipmentKind,optional: null == optional ? _self.optional : optional // ignore: cast_nullable_to_non_nullable
as bool,catalogId: freezed == catalogId ? _self.catalogId : catalogId // ignore: cast_nullable_to_non_nullable
as String?,specifications: null == specifications ? _self._specifications : specifications // ignore: cast_nullable_to_non_nullable
as Map<String, String>,
  ));
}


}


/// @nodoc
mixin _$EquipmentProfile {

 String get id; String get name; List<Equipment> get items;
/// Create a copy of EquipmentProfile
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$EquipmentProfileCopyWith<EquipmentProfile> get copyWith => _$EquipmentProfileCopyWithImpl<EquipmentProfile>(this as EquipmentProfile, _$identity);

  /// Serializes this EquipmentProfile to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is EquipmentProfile&&(identical(other.id, id) || other.id == id)&&(identical(other.name, name) || other.name == name)&&const DeepCollectionEquality().equals(other.items, items));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,name,const DeepCollectionEquality().hash(items));

@override
String toString() {
  return 'EquipmentProfile(id: $id, name: $name, items: $items)';
}


}

/// @nodoc
abstract mixin class $EquipmentProfileCopyWith<$Res>  {
  factory $EquipmentProfileCopyWith(EquipmentProfile value, $Res Function(EquipmentProfile) _then) = _$EquipmentProfileCopyWithImpl;
@useResult
$Res call({
 String id, String name, List<Equipment> items
});




}
/// @nodoc
class _$EquipmentProfileCopyWithImpl<$Res>
    implements $EquipmentProfileCopyWith<$Res> {
  _$EquipmentProfileCopyWithImpl(this._self, this._then);

  final EquipmentProfile _self;
  final $Res Function(EquipmentProfile) _then;

/// Create a copy of EquipmentProfile
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? name = null,Object? items = null,}) {
  return _then(_self.copyWith(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,items: null == items ? _self.items : items // ignore: cast_nullable_to_non_nullable
as List<Equipment>,
  ));
}

}


/// Adds pattern-matching-related methods to [EquipmentProfile].
extension EquipmentProfilePatterns on EquipmentProfile {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _EquipmentProfile value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _EquipmentProfile() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _EquipmentProfile value)  $default,){
final _that = this;
switch (_that) {
case _EquipmentProfile():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _EquipmentProfile value)?  $default,){
final _that = this;
switch (_that) {
case _EquipmentProfile() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String name,  List<Equipment> items)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _EquipmentProfile() when $default != null:
return $default(_that.id,_that.name,_that.items);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String name,  List<Equipment> items)  $default,) {final _that = this;
switch (_that) {
case _EquipmentProfile():
return $default(_that.id,_that.name,_that.items);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String name,  List<Equipment> items)?  $default,) {final _that = this;
switch (_that) {
case _EquipmentProfile() when $default != null:
return $default(_that.id,_that.name,_that.items);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _EquipmentProfile implements EquipmentProfile {
  const _EquipmentProfile({required this.id, required this.name, final  List<Equipment> items = const []}): _items = items;
  factory _EquipmentProfile.fromJson(Map<String, dynamic> json) => _$EquipmentProfileFromJson(json);

@override final  String id;
@override final  String name;
 final  List<Equipment> _items;
@override@JsonKey() List<Equipment> get items {
  if (_items is EqualUnmodifiableListView) return _items;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_items);
}


/// Create a copy of EquipmentProfile
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$EquipmentProfileCopyWith<_EquipmentProfile> get copyWith => __$EquipmentProfileCopyWithImpl<_EquipmentProfile>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$EquipmentProfileToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _EquipmentProfile&&(identical(other.id, id) || other.id == id)&&(identical(other.name, name) || other.name == name)&&const DeepCollectionEquality().equals(other._items, _items));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,name,const DeepCollectionEquality().hash(_items));

@override
String toString() {
  return 'EquipmentProfile(id: $id, name: $name, items: $items)';
}


}

/// @nodoc
abstract mixin class _$EquipmentProfileCopyWith<$Res> implements $EquipmentProfileCopyWith<$Res> {
  factory _$EquipmentProfileCopyWith(_EquipmentProfile value, $Res Function(_EquipmentProfile) _then) = __$EquipmentProfileCopyWithImpl;
@override @useResult
$Res call({
 String id, String name, List<Equipment> items
});




}
/// @nodoc
class __$EquipmentProfileCopyWithImpl<$Res>
    implements _$EquipmentProfileCopyWith<$Res> {
  __$EquipmentProfileCopyWithImpl(this._self, this._then);

  final _EquipmentProfile _self;
  final $Res Function(_EquipmentProfile) _then;

/// Create a copy of EquipmentProfile
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? name = null,Object? items = null,}) {
  return _then(_EquipmentProfile(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,items: null == items ? _self._items : items // ignore: cast_nullable_to_non_nullable
as List<Equipment>,
  ));
}


}


/// @nodoc
mixin _$AstronomicalVisibility {

 String get label; DataSource get source; DateTime? get start; DateTime? get end;
/// Create a copy of AstronomicalVisibility
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$AstronomicalVisibilityCopyWith<AstronomicalVisibility> get copyWith => _$AstronomicalVisibilityCopyWithImpl<AstronomicalVisibility>(this as AstronomicalVisibility, _$identity);

  /// Serializes this AstronomicalVisibility to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is AstronomicalVisibility&&(identical(other.label, label) || other.label == label)&&(identical(other.source, source) || other.source == source)&&(identical(other.start, start) || other.start == start)&&(identical(other.end, end) || other.end == end));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,label,source,start,end);

@override
String toString() {
  return 'AstronomicalVisibility(label: $label, source: $source, start: $start, end: $end)';
}


}

/// @nodoc
abstract mixin class $AstronomicalVisibilityCopyWith<$Res>  {
  factory $AstronomicalVisibilityCopyWith(AstronomicalVisibility value, $Res Function(AstronomicalVisibility) _then) = _$AstronomicalVisibilityCopyWithImpl;
@useResult
$Res call({
 String label, DataSource source, DateTime? start, DateTime? end
});




}
/// @nodoc
class _$AstronomicalVisibilityCopyWithImpl<$Res>
    implements $AstronomicalVisibilityCopyWith<$Res> {
  _$AstronomicalVisibilityCopyWithImpl(this._self, this._then);

  final AstronomicalVisibility _self;
  final $Res Function(AstronomicalVisibility) _then;

/// Create a copy of AstronomicalVisibility
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? label = null,Object? source = null,Object? start = freezed,Object? end = freezed,}) {
  return _then(_self.copyWith(
label: null == label ? _self.label : label // ignore: cast_nullable_to_non_nullable
as String,source: null == source ? _self.source : source // ignore: cast_nullable_to_non_nullable
as DataSource,start: freezed == start ? _self.start : start // ignore: cast_nullable_to_non_nullable
as DateTime?,end: freezed == end ? _self.end : end // ignore: cast_nullable_to_non_nullable
as DateTime?,
  ));
}

}


/// Adds pattern-matching-related methods to [AstronomicalVisibility].
extension AstronomicalVisibilityPatterns on AstronomicalVisibility {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _AstronomicalVisibility value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _AstronomicalVisibility() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _AstronomicalVisibility value)  $default,){
final _that = this;
switch (_that) {
case _AstronomicalVisibility():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _AstronomicalVisibility value)?  $default,){
final _that = this;
switch (_that) {
case _AstronomicalVisibility() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String label,  DataSource source,  DateTime? start,  DateTime? end)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _AstronomicalVisibility() when $default != null:
return $default(_that.label,_that.source,_that.start,_that.end);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String label,  DataSource source,  DateTime? start,  DateTime? end)  $default,) {final _that = this;
switch (_that) {
case _AstronomicalVisibility():
return $default(_that.label,_that.source,_that.start,_that.end);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String label,  DataSource source,  DateTime? start,  DateTime? end)?  $default,) {final _that = this;
switch (_that) {
case _AstronomicalVisibility() when $default != null:
return $default(_that.label,_that.source,_that.start,_that.end);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _AstronomicalVisibility implements AstronomicalVisibility {
  const _AstronomicalVisibility({required this.label, this.source = DataSource.demo, this.start, this.end});
  factory _AstronomicalVisibility.fromJson(Map<String, dynamic> json) => _$AstronomicalVisibilityFromJson(json);

@override final  String label;
@override@JsonKey() final  DataSource source;
@override final  DateTime? start;
@override final  DateTime? end;

/// Create a copy of AstronomicalVisibility
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$AstronomicalVisibilityCopyWith<_AstronomicalVisibility> get copyWith => __$AstronomicalVisibilityCopyWithImpl<_AstronomicalVisibility>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$AstronomicalVisibilityToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _AstronomicalVisibility&&(identical(other.label, label) || other.label == label)&&(identical(other.source, source) || other.source == source)&&(identical(other.start, start) || other.start == start)&&(identical(other.end, end) || other.end == end));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,label,source,start,end);

@override
String toString() {
  return 'AstronomicalVisibility(label: $label, source: $source, start: $start, end: $end)';
}


}

/// @nodoc
abstract mixin class _$AstronomicalVisibilityCopyWith<$Res> implements $AstronomicalVisibilityCopyWith<$Res> {
  factory _$AstronomicalVisibilityCopyWith(_AstronomicalVisibility value, $Res Function(_AstronomicalVisibility) _then) = __$AstronomicalVisibilityCopyWithImpl;
@override @useResult
$Res call({
 String label, DataSource source, DateTime? start, DateTime? end
});




}
/// @nodoc
class __$AstronomicalVisibilityCopyWithImpl<$Res>
    implements _$AstronomicalVisibilityCopyWith<$Res> {
  __$AstronomicalVisibilityCopyWithImpl(this._self, this._then);

  final _AstronomicalVisibility _self;
  final $Res Function(_AstronomicalVisibility) _then;

/// Create a copy of AstronomicalVisibility
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? label = null,Object? source = null,Object? start = freezed,Object? end = freezed,}) {
  return _then(_AstronomicalVisibility(
label: null == label ? _self.label : label // ignore: cast_nullable_to_non_nullable
as String,source: null == source ? _self.source : source // ignore: cast_nullable_to_non_nullable
as DataSource,start: freezed == start ? _self.start : start // ignore: cast_nullable_to_non_nullable
as DateTime?,end: freezed == end ? _self.end : end // ignore: cast_nullable_to_non_nullable
as DateTime?,
  ));
}


}


/// @nodoc
mixin _$CelestialTarget {

 String get id; String get name; TargetKind get kind; String get description; String get constellation; String get image; double? get magnitude; String? get angularSize; AstronomicalVisibility? get visibility; List<String> get suitableEquipment;
/// Create a copy of CelestialTarget
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$CelestialTargetCopyWith<CelestialTarget> get copyWith => _$CelestialTargetCopyWithImpl<CelestialTarget>(this as CelestialTarget, _$identity);

  /// Serializes this CelestialTarget to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is CelestialTarget&&(identical(other.id, id) || other.id == id)&&(identical(other.name, name) || other.name == name)&&(identical(other.kind, kind) || other.kind == kind)&&(identical(other.description, description) || other.description == description)&&(identical(other.constellation, constellation) || other.constellation == constellation)&&(identical(other.image, image) || other.image == image)&&(identical(other.magnitude, magnitude) || other.magnitude == magnitude)&&(identical(other.angularSize, angularSize) || other.angularSize == angularSize)&&(identical(other.visibility, visibility) || other.visibility == visibility)&&const DeepCollectionEquality().equals(other.suitableEquipment, suitableEquipment));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,name,kind,description,constellation,image,magnitude,angularSize,visibility,const DeepCollectionEquality().hash(suitableEquipment));

@override
String toString() {
  return 'CelestialTarget(id: $id, name: $name, kind: $kind, description: $description, constellation: $constellation, image: $image, magnitude: $magnitude, angularSize: $angularSize, visibility: $visibility, suitableEquipment: $suitableEquipment)';
}


}

/// @nodoc
abstract mixin class $CelestialTargetCopyWith<$Res>  {
  factory $CelestialTargetCopyWith(CelestialTarget value, $Res Function(CelestialTarget) _then) = _$CelestialTargetCopyWithImpl;
@useResult
$Res call({
 String id, String name, TargetKind kind, String description, String constellation, String image, double? magnitude, String? angularSize, AstronomicalVisibility? visibility, List<String> suitableEquipment
});


$AstronomicalVisibilityCopyWith<$Res>? get visibility;

}
/// @nodoc
class _$CelestialTargetCopyWithImpl<$Res>
    implements $CelestialTargetCopyWith<$Res> {
  _$CelestialTargetCopyWithImpl(this._self, this._then);

  final CelestialTarget _self;
  final $Res Function(CelestialTarget) _then;

/// Create a copy of CelestialTarget
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? name = null,Object? kind = null,Object? description = null,Object? constellation = null,Object? image = null,Object? magnitude = freezed,Object? angularSize = freezed,Object? visibility = freezed,Object? suitableEquipment = null,}) {
  return _then(_self.copyWith(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,kind: null == kind ? _self.kind : kind // ignore: cast_nullable_to_non_nullable
as TargetKind,description: null == description ? _self.description : description // ignore: cast_nullable_to_non_nullable
as String,constellation: null == constellation ? _self.constellation : constellation // ignore: cast_nullable_to_non_nullable
as String,image: null == image ? _self.image : image // ignore: cast_nullable_to_non_nullable
as String,magnitude: freezed == magnitude ? _self.magnitude : magnitude // ignore: cast_nullable_to_non_nullable
as double?,angularSize: freezed == angularSize ? _self.angularSize : angularSize // ignore: cast_nullable_to_non_nullable
as String?,visibility: freezed == visibility ? _self.visibility : visibility // ignore: cast_nullable_to_non_nullable
as AstronomicalVisibility?,suitableEquipment: null == suitableEquipment ? _self.suitableEquipment : suitableEquipment // ignore: cast_nullable_to_non_nullable
as List<String>,
  ));
}
/// Create a copy of CelestialTarget
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$AstronomicalVisibilityCopyWith<$Res>? get visibility {
    if (_self.visibility == null) {
    return null;
  }

  return $AstronomicalVisibilityCopyWith<$Res>(_self.visibility!, (value) {
    return _then(_self.copyWith(visibility: value));
  });
}
}


/// Adds pattern-matching-related methods to [CelestialTarget].
extension CelestialTargetPatterns on CelestialTarget {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _CelestialTarget value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _CelestialTarget() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _CelestialTarget value)  $default,){
final _that = this;
switch (_that) {
case _CelestialTarget():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _CelestialTarget value)?  $default,){
final _that = this;
switch (_that) {
case _CelestialTarget() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String name,  TargetKind kind,  String description,  String constellation,  String image,  double? magnitude,  String? angularSize,  AstronomicalVisibility? visibility,  List<String> suitableEquipment)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _CelestialTarget() when $default != null:
return $default(_that.id,_that.name,_that.kind,_that.description,_that.constellation,_that.image,_that.magnitude,_that.angularSize,_that.visibility,_that.suitableEquipment);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String name,  TargetKind kind,  String description,  String constellation,  String image,  double? magnitude,  String? angularSize,  AstronomicalVisibility? visibility,  List<String> suitableEquipment)  $default,) {final _that = this;
switch (_that) {
case _CelestialTarget():
return $default(_that.id,_that.name,_that.kind,_that.description,_that.constellation,_that.image,_that.magnitude,_that.angularSize,_that.visibility,_that.suitableEquipment);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String name,  TargetKind kind,  String description,  String constellation,  String image,  double? magnitude,  String? angularSize,  AstronomicalVisibility? visibility,  List<String> suitableEquipment)?  $default,) {final _that = this;
switch (_that) {
case _CelestialTarget() when $default != null:
return $default(_that.id,_that.name,_that.kind,_that.description,_that.constellation,_that.image,_that.magnitude,_that.angularSize,_that.visibility,_that.suitableEquipment);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _CelestialTarget implements CelestialTarget {
  const _CelestialTarget({required this.id, required this.name, required this.kind, required this.description, required this.constellation, required this.image, this.magnitude, this.angularSize, this.visibility, final  List<String> suitableEquipment = const []}): _suitableEquipment = suitableEquipment;
  factory _CelestialTarget.fromJson(Map<String, dynamic> json) => _$CelestialTargetFromJson(json);

@override final  String id;
@override final  String name;
@override final  TargetKind kind;
@override final  String description;
@override final  String constellation;
@override final  String image;
@override final  double? magnitude;
@override final  String? angularSize;
@override final  AstronomicalVisibility? visibility;
 final  List<String> _suitableEquipment;
@override@JsonKey() List<String> get suitableEquipment {
  if (_suitableEquipment is EqualUnmodifiableListView) return _suitableEquipment;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_suitableEquipment);
}


/// Create a copy of CelestialTarget
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$CelestialTargetCopyWith<_CelestialTarget> get copyWith => __$CelestialTargetCopyWithImpl<_CelestialTarget>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$CelestialTargetToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _CelestialTarget&&(identical(other.id, id) || other.id == id)&&(identical(other.name, name) || other.name == name)&&(identical(other.kind, kind) || other.kind == kind)&&(identical(other.description, description) || other.description == description)&&(identical(other.constellation, constellation) || other.constellation == constellation)&&(identical(other.image, image) || other.image == image)&&(identical(other.magnitude, magnitude) || other.magnitude == magnitude)&&(identical(other.angularSize, angularSize) || other.angularSize == angularSize)&&(identical(other.visibility, visibility) || other.visibility == visibility)&&const DeepCollectionEquality().equals(other._suitableEquipment, _suitableEquipment));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,name,kind,description,constellation,image,magnitude,angularSize,visibility,const DeepCollectionEquality().hash(_suitableEquipment));

@override
String toString() {
  return 'CelestialTarget(id: $id, name: $name, kind: $kind, description: $description, constellation: $constellation, image: $image, magnitude: $magnitude, angularSize: $angularSize, visibility: $visibility, suitableEquipment: $suitableEquipment)';
}


}

/// @nodoc
abstract mixin class _$CelestialTargetCopyWith<$Res> implements $CelestialTargetCopyWith<$Res> {
  factory _$CelestialTargetCopyWith(_CelestialTarget value, $Res Function(_CelestialTarget) _then) = __$CelestialTargetCopyWithImpl;
@override @useResult
$Res call({
 String id, String name, TargetKind kind, String description, String constellation, String image, double? magnitude, String? angularSize, AstronomicalVisibility? visibility, List<String> suitableEquipment
});


@override $AstronomicalVisibilityCopyWith<$Res>? get visibility;

}
/// @nodoc
class __$CelestialTargetCopyWithImpl<$Res>
    implements _$CelestialTargetCopyWith<$Res> {
  __$CelestialTargetCopyWithImpl(this._self, this._then);

  final _CelestialTarget _self;
  final $Res Function(_CelestialTarget) _then;

/// Create a copy of CelestialTarget
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? name = null,Object? kind = null,Object? description = null,Object? constellation = null,Object? image = null,Object? magnitude = freezed,Object? angularSize = freezed,Object? visibility = freezed,Object? suitableEquipment = null,}) {
  return _then(_CelestialTarget(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,kind: null == kind ? _self.kind : kind // ignore: cast_nullable_to_non_nullable
as TargetKind,description: null == description ? _self.description : description // ignore: cast_nullable_to_non_nullable
as String,constellation: null == constellation ? _self.constellation : constellation // ignore: cast_nullable_to_non_nullable
as String,image: null == image ? _self.image : image // ignore: cast_nullable_to_non_nullable
as String,magnitude: freezed == magnitude ? _self.magnitude : magnitude // ignore: cast_nullable_to_non_nullable
as double?,angularSize: freezed == angularSize ? _self.angularSize : angularSize // ignore: cast_nullable_to_non_nullable
as String?,visibility: freezed == visibility ? _self.visibility : visibility // ignore: cast_nullable_to_non_nullable
as AstronomicalVisibility?,suitableEquipment: null == suitableEquipment ? _self._suitableEquipment : suitableEquipment // ignore: cast_nullable_to_non_nullable
as List<String>,
  ));
}

/// Create a copy of CelestialTarget
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$AstronomicalVisibilityCopyWith<$Res>? get visibility {
    if (_self.visibility == null) {
    return null;
  }

  return $AstronomicalVisibilityCopyWith<$Res>(_self.visibility!, (value) {
    return _then(_self.copyWith(visibility: value));
  });
}
}


/// @nodoc
mixin _$TargetRequest {

 String get targetId; Priority get priority; int get minutes; String get preferences; bool get mustSee;
/// Create a copy of TargetRequest
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$TargetRequestCopyWith<TargetRequest> get copyWith => _$TargetRequestCopyWithImpl<TargetRequest>(this as TargetRequest, _$identity);

  /// Serializes this TargetRequest to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is TargetRequest&&(identical(other.targetId, targetId) || other.targetId == targetId)&&(identical(other.priority, priority) || other.priority == priority)&&(identical(other.minutes, minutes) || other.minutes == minutes)&&(identical(other.preferences, preferences) || other.preferences == preferences)&&(identical(other.mustSee, mustSee) || other.mustSee == mustSee));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,targetId,priority,minutes,preferences,mustSee);

@override
String toString() {
  return 'TargetRequest(targetId: $targetId, priority: $priority, minutes: $minutes, preferences: $preferences, mustSee: $mustSee)';
}


}

/// @nodoc
abstract mixin class $TargetRequestCopyWith<$Res>  {
  factory $TargetRequestCopyWith(TargetRequest value, $Res Function(TargetRequest) _then) = _$TargetRequestCopyWithImpl;
@useResult
$Res call({
 String targetId, Priority priority, int minutes, String preferences, bool mustSee
});




}
/// @nodoc
class _$TargetRequestCopyWithImpl<$Res>
    implements $TargetRequestCopyWith<$Res> {
  _$TargetRequestCopyWithImpl(this._self, this._then);

  final TargetRequest _self;
  final $Res Function(TargetRequest) _then;

/// Create a copy of TargetRequest
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? targetId = null,Object? priority = null,Object? minutes = null,Object? preferences = null,Object? mustSee = null,}) {
  return _then(_self.copyWith(
targetId: null == targetId ? _self.targetId : targetId // ignore: cast_nullable_to_non_nullable
as String,priority: null == priority ? _self.priority : priority // ignore: cast_nullable_to_non_nullable
as Priority,minutes: null == minutes ? _self.minutes : minutes // ignore: cast_nullable_to_non_nullable
as int,preferences: null == preferences ? _self.preferences : preferences // ignore: cast_nullable_to_non_nullable
as String,mustSee: null == mustSee ? _self.mustSee : mustSee // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}

}


/// Adds pattern-matching-related methods to [TargetRequest].
extension TargetRequestPatterns on TargetRequest {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _TargetRequest value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _TargetRequest() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _TargetRequest value)  $default,){
final _that = this;
switch (_that) {
case _TargetRequest():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _TargetRequest value)?  $default,){
final _that = this;
switch (_that) {
case _TargetRequest() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String targetId,  Priority priority,  int minutes,  String preferences,  bool mustSee)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _TargetRequest() when $default != null:
return $default(_that.targetId,_that.priority,_that.minutes,_that.preferences,_that.mustSee);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String targetId,  Priority priority,  int minutes,  String preferences,  bool mustSee)  $default,) {final _that = this;
switch (_that) {
case _TargetRequest():
return $default(_that.targetId,_that.priority,_that.minutes,_that.preferences,_that.mustSee);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String targetId,  Priority priority,  int minutes,  String preferences,  bool mustSee)?  $default,) {final _that = this;
switch (_that) {
case _TargetRequest() when $default != null:
return $default(_that.targetId,_that.priority,_that.minutes,_that.preferences,_that.mustSee);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _TargetRequest implements TargetRequest {
  const _TargetRequest({required this.targetId, this.priority = Priority.medium, this.minutes = 20, this.preferences = '', this.mustSee = false});
  factory _TargetRequest.fromJson(Map<String, dynamic> json) => _$TargetRequestFromJson(json);

@override final  String targetId;
@override@JsonKey() final  Priority priority;
@override@JsonKey() final  int minutes;
@override@JsonKey() final  String preferences;
@override@JsonKey() final  bool mustSee;

/// Create a copy of TargetRequest
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$TargetRequestCopyWith<_TargetRequest> get copyWith => __$TargetRequestCopyWithImpl<_TargetRequest>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$TargetRequestToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _TargetRequest&&(identical(other.targetId, targetId) || other.targetId == targetId)&&(identical(other.priority, priority) || other.priority == priority)&&(identical(other.minutes, minutes) || other.minutes == minutes)&&(identical(other.preferences, preferences) || other.preferences == preferences)&&(identical(other.mustSee, mustSee) || other.mustSee == mustSee));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,targetId,priority,minutes,preferences,mustSee);

@override
String toString() {
  return 'TargetRequest(targetId: $targetId, priority: $priority, minutes: $minutes, preferences: $preferences, mustSee: $mustSee)';
}


}

/// @nodoc
abstract mixin class _$TargetRequestCopyWith<$Res> implements $TargetRequestCopyWith<$Res> {
  factory _$TargetRequestCopyWith(_TargetRequest value, $Res Function(_TargetRequest) _then) = __$TargetRequestCopyWithImpl;
@override @useResult
$Res call({
 String targetId, Priority priority, int minutes, String preferences, bool mustSee
});




}
/// @nodoc
class __$TargetRequestCopyWithImpl<$Res>
    implements _$TargetRequestCopyWith<$Res> {
  __$TargetRequestCopyWithImpl(this._self, this._then);

  final _TargetRequest _self;
  final $Res Function(_TargetRequest) _then;

/// Create a copy of TargetRequest
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? targetId = null,Object? priority = null,Object? minutes = null,Object? preferences = null,Object? mustSee = null,}) {
  return _then(_TargetRequest(
targetId: null == targetId ? _self.targetId : targetId // ignore: cast_nullable_to_non_nullable
as String,priority: null == priority ? _self.priority : priority // ignore: cast_nullable_to_non_nullable
as Priority,minutes: null == minutes ? _self.minutes : minutes // ignore: cast_nullable_to_non_nullable
as int,preferences: null == preferences ? _self.preferences : preferences // ignore: cast_nullable_to_non_nullable
as String,mustSee: null == mustSee ? _self.mustSee : mustSee // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}


}


/// @nodoc
mixin _$ObservationRequirements {

 String get name; DateTime get start; DateTime get end; int get minutes; AvailabilityMode get availability; int get setupMinutes; DateTime? get returnDeadline; ObservationMode get mode; Coordinates? get origin; LocationMode get locationMode; double? get maxTravelKm; String get skyPreferences; String get accessibility; String get equipmentRestrictions;
/// Create a copy of ObservationRequirements
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ObservationRequirementsCopyWith<ObservationRequirements> get copyWith => _$ObservationRequirementsCopyWithImpl<ObservationRequirements>(this as ObservationRequirements, _$identity);

  /// Serializes this ObservationRequirements to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ObservationRequirements&&(identical(other.name, name) || other.name == name)&&(identical(other.start, start) || other.start == start)&&(identical(other.end, end) || other.end == end)&&(identical(other.minutes, minutes) || other.minutes == minutes)&&(identical(other.availability, availability) || other.availability == availability)&&(identical(other.setupMinutes, setupMinutes) || other.setupMinutes == setupMinutes)&&(identical(other.returnDeadline, returnDeadline) || other.returnDeadline == returnDeadline)&&(identical(other.mode, mode) || other.mode == mode)&&(identical(other.origin, origin) || other.origin == origin)&&(identical(other.locationMode, locationMode) || other.locationMode == locationMode)&&(identical(other.maxTravelKm, maxTravelKm) || other.maxTravelKm == maxTravelKm)&&(identical(other.skyPreferences, skyPreferences) || other.skyPreferences == skyPreferences)&&(identical(other.accessibility, accessibility) || other.accessibility == accessibility)&&(identical(other.equipmentRestrictions, equipmentRestrictions) || other.equipmentRestrictions == equipmentRestrictions));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,name,start,end,minutes,availability,setupMinutes,returnDeadline,mode,origin,locationMode,maxTravelKm,skyPreferences,accessibility,equipmentRestrictions);

@override
String toString() {
  return 'ObservationRequirements(name: $name, start: $start, end: $end, minutes: $minutes, availability: $availability, setupMinutes: $setupMinutes, returnDeadline: $returnDeadline, mode: $mode, origin: $origin, locationMode: $locationMode, maxTravelKm: $maxTravelKm, skyPreferences: $skyPreferences, accessibility: $accessibility, equipmentRestrictions: $equipmentRestrictions)';
}


}

/// @nodoc
abstract mixin class $ObservationRequirementsCopyWith<$Res>  {
  factory $ObservationRequirementsCopyWith(ObservationRequirements value, $Res Function(ObservationRequirements) _then) = _$ObservationRequirementsCopyWithImpl;
@useResult
$Res call({
 String name, DateTime start, DateTime end, int minutes, AvailabilityMode availability, int setupMinutes, DateTime? returnDeadline, ObservationMode mode, Coordinates? origin, LocationMode locationMode, double? maxTravelKm, String skyPreferences, String accessibility, String equipmentRestrictions
});


$CoordinatesCopyWith<$Res>? get origin;

}
/// @nodoc
class _$ObservationRequirementsCopyWithImpl<$Res>
    implements $ObservationRequirementsCopyWith<$Res> {
  _$ObservationRequirementsCopyWithImpl(this._self, this._then);

  final ObservationRequirements _self;
  final $Res Function(ObservationRequirements) _then;

/// Create a copy of ObservationRequirements
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? name = null,Object? start = null,Object? end = null,Object? minutes = null,Object? availability = null,Object? setupMinutes = null,Object? returnDeadline = freezed,Object? mode = null,Object? origin = freezed,Object? locationMode = null,Object? maxTravelKm = freezed,Object? skyPreferences = null,Object? accessibility = null,Object? equipmentRestrictions = null,}) {
  return _then(_self.copyWith(
name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,start: null == start ? _self.start : start // ignore: cast_nullable_to_non_nullable
as DateTime,end: null == end ? _self.end : end // ignore: cast_nullable_to_non_nullable
as DateTime,minutes: null == minutes ? _self.minutes : minutes // ignore: cast_nullable_to_non_nullable
as int,availability: null == availability ? _self.availability : availability // ignore: cast_nullable_to_non_nullable
as AvailabilityMode,setupMinutes: null == setupMinutes ? _self.setupMinutes : setupMinutes // ignore: cast_nullable_to_non_nullable
as int,returnDeadline: freezed == returnDeadline ? _self.returnDeadline : returnDeadline // ignore: cast_nullable_to_non_nullable
as DateTime?,mode: null == mode ? _self.mode : mode // ignore: cast_nullable_to_non_nullable
as ObservationMode,origin: freezed == origin ? _self.origin : origin // ignore: cast_nullable_to_non_nullable
as Coordinates?,locationMode: null == locationMode ? _self.locationMode : locationMode // ignore: cast_nullable_to_non_nullable
as LocationMode,maxTravelKm: freezed == maxTravelKm ? _self.maxTravelKm : maxTravelKm // ignore: cast_nullable_to_non_nullable
as double?,skyPreferences: null == skyPreferences ? _self.skyPreferences : skyPreferences // ignore: cast_nullable_to_non_nullable
as String,accessibility: null == accessibility ? _self.accessibility : accessibility // ignore: cast_nullable_to_non_nullable
as String,equipmentRestrictions: null == equipmentRestrictions ? _self.equipmentRestrictions : equipmentRestrictions // ignore: cast_nullable_to_non_nullable
as String,
  ));
}
/// Create a copy of ObservationRequirements
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$CoordinatesCopyWith<$Res>? get origin {
    if (_self.origin == null) {
    return null;
  }

  return $CoordinatesCopyWith<$Res>(_self.origin!, (value) {
    return _then(_self.copyWith(origin: value));
  });
}
}


/// Adds pattern-matching-related methods to [ObservationRequirements].
extension ObservationRequirementsPatterns on ObservationRequirements {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _ObservationRequirements value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _ObservationRequirements() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _ObservationRequirements value)  $default,){
final _that = this;
switch (_that) {
case _ObservationRequirements():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _ObservationRequirements value)?  $default,){
final _that = this;
switch (_that) {
case _ObservationRequirements() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String name,  DateTime start,  DateTime end,  int minutes,  AvailabilityMode availability,  int setupMinutes,  DateTime? returnDeadline,  ObservationMode mode,  Coordinates? origin,  LocationMode locationMode,  double? maxTravelKm,  String skyPreferences,  String accessibility,  String equipmentRestrictions)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _ObservationRequirements() when $default != null:
return $default(_that.name,_that.start,_that.end,_that.minutes,_that.availability,_that.setupMinutes,_that.returnDeadline,_that.mode,_that.origin,_that.locationMode,_that.maxTravelKm,_that.skyPreferences,_that.accessibility,_that.equipmentRestrictions);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String name,  DateTime start,  DateTime end,  int minutes,  AvailabilityMode availability,  int setupMinutes,  DateTime? returnDeadline,  ObservationMode mode,  Coordinates? origin,  LocationMode locationMode,  double? maxTravelKm,  String skyPreferences,  String accessibility,  String equipmentRestrictions)  $default,) {final _that = this;
switch (_that) {
case _ObservationRequirements():
return $default(_that.name,_that.start,_that.end,_that.minutes,_that.availability,_that.setupMinutes,_that.returnDeadline,_that.mode,_that.origin,_that.locationMode,_that.maxTravelKm,_that.skyPreferences,_that.accessibility,_that.equipmentRestrictions);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String name,  DateTime start,  DateTime end,  int minutes,  AvailabilityMode availability,  int setupMinutes,  DateTime? returnDeadline,  ObservationMode mode,  Coordinates? origin,  LocationMode locationMode,  double? maxTravelKm,  String skyPreferences,  String accessibility,  String equipmentRestrictions)?  $default,) {final _that = this;
switch (_that) {
case _ObservationRequirements() when $default != null:
return $default(_that.name,_that.start,_that.end,_that.minutes,_that.availability,_that.setupMinutes,_that.returnDeadline,_that.mode,_that.origin,_that.locationMode,_that.maxTravelKm,_that.skyPreferences,_that.accessibility,_that.equipmentRestrictions);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _ObservationRequirements implements ObservationRequirements {
  const _ObservationRequirements({this.name = '', required this.start, required this.end, this.minutes = 120, this.availability = AvailabilityMode.fixed, this.setupMinutes = 0, this.returnDeadline, this.mode = ObservationMode.visual, this.origin, this.locationMode = LocationMode.exact, this.maxTravelKm, this.skyPreferences = '', this.accessibility = '', this.equipmentRestrictions = ''});
  factory _ObservationRequirements.fromJson(Map<String, dynamic> json) => _$ObservationRequirementsFromJson(json);

@override@JsonKey() final  String name;
@override final  DateTime start;
@override final  DateTime end;
@override@JsonKey() final  int minutes;
@override@JsonKey() final  AvailabilityMode availability;
@override@JsonKey() final  int setupMinutes;
@override final  DateTime? returnDeadline;
@override@JsonKey() final  ObservationMode mode;
@override final  Coordinates? origin;
@override@JsonKey() final  LocationMode locationMode;
@override final  double? maxTravelKm;
@override@JsonKey() final  String skyPreferences;
@override@JsonKey() final  String accessibility;
@override@JsonKey() final  String equipmentRestrictions;

/// Create a copy of ObservationRequirements
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$ObservationRequirementsCopyWith<_ObservationRequirements> get copyWith => __$ObservationRequirementsCopyWithImpl<_ObservationRequirements>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$ObservationRequirementsToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _ObservationRequirements&&(identical(other.name, name) || other.name == name)&&(identical(other.start, start) || other.start == start)&&(identical(other.end, end) || other.end == end)&&(identical(other.minutes, minutes) || other.minutes == minutes)&&(identical(other.availability, availability) || other.availability == availability)&&(identical(other.setupMinutes, setupMinutes) || other.setupMinutes == setupMinutes)&&(identical(other.returnDeadline, returnDeadline) || other.returnDeadline == returnDeadline)&&(identical(other.mode, mode) || other.mode == mode)&&(identical(other.origin, origin) || other.origin == origin)&&(identical(other.locationMode, locationMode) || other.locationMode == locationMode)&&(identical(other.maxTravelKm, maxTravelKm) || other.maxTravelKm == maxTravelKm)&&(identical(other.skyPreferences, skyPreferences) || other.skyPreferences == skyPreferences)&&(identical(other.accessibility, accessibility) || other.accessibility == accessibility)&&(identical(other.equipmentRestrictions, equipmentRestrictions) || other.equipmentRestrictions == equipmentRestrictions));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,name,start,end,minutes,availability,setupMinutes,returnDeadline,mode,origin,locationMode,maxTravelKm,skyPreferences,accessibility,equipmentRestrictions);

@override
String toString() {
  return 'ObservationRequirements(name: $name, start: $start, end: $end, minutes: $minutes, availability: $availability, setupMinutes: $setupMinutes, returnDeadline: $returnDeadline, mode: $mode, origin: $origin, locationMode: $locationMode, maxTravelKm: $maxTravelKm, skyPreferences: $skyPreferences, accessibility: $accessibility, equipmentRestrictions: $equipmentRestrictions)';
}


}

/// @nodoc
abstract mixin class _$ObservationRequirementsCopyWith<$Res> implements $ObservationRequirementsCopyWith<$Res> {
  factory _$ObservationRequirementsCopyWith(_ObservationRequirements value, $Res Function(_ObservationRequirements) _then) = __$ObservationRequirementsCopyWithImpl;
@override @useResult
$Res call({
 String name, DateTime start, DateTime end, int minutes, AvailabilityMode availability, int setupMinutes, DateTime? returnDeadline, ObservationMode mode, Coordinates? origin, LocationMode locationMode, double? maxTravelKm, String skyPreferences, String accessibility, String equipmentRestrictions
});


@override $CoordinatesCopyWith<$Res>? get origin;

}
/// @nodoc
class __$ObservationRequirementsCopyWithImpl<$Res>
    implements _$ObservationRequirementsCopyWith<$Res> {
  __$ObservationRequirementsCopyWithImpl(this._self, this._then);

  final _ObservationRequirements _self;
  final $Res Function(_ObservationRequirements) _then;

/// Create a copy of ObservationRequirements
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? name = null,Object? start = null,Object? end = null,Object? minutes = null,Object? availability = null,Object? setupMinutes = null,Object? returnDeadline = freezed,Object? mode = null,Object? origin = freezed,Object? locationMode = null,Object? maxTravelKm = freezed,Object? skyPreferences = null,Object? accessibility = null,Object? equipmentRestrictions = null,}) {
  return _then(_ObservationRequirements(
name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,start: null == start ? _self.start : start // ignore: cast_nullable_to_non_nullable
as DateTime,end: null == end ? _self.end : end // ignore: cast_nullable_to_non_nullable
as DateTime,minutes: null == minutes ? _self.minutes : minutes // ignore: cast_nullable_to_non_nullable
as int,availability: null == availability ? _self.availability : availability // ignore: cast_nullable_to_non_nullable
as AvailabilityMode,setupMinutes: null == setupMinutes ? _self.setupMinutes : setupMinutes // ignore: cast_nullable_to_non_nullable
as int,returnDeadline: freezed == returnDeadline ? _self.returnDeadline : returnDeadline // ignore: cast_nullable_to_non_nullable
as DateTime?,mode: null == mode ? _self.mode : mode // ignore: cast_nullable_to_non_nullable
as ObservationMode,origin: freezed == origin ? _self.origin : origin // ignore: cast_nullable_to_non_nullable
as Coordinates?,locationMode: null == locationMode ? _self.locationMode : locationMode // ignore: cast_nullable_to_non_nullable
as LocationMode,maxTravelKm: freezed == maxTravelKm ? _self.maxTravelKm : maxTravelKm // ignore: cast_nullable_to_non_nullable
as double?,skyPreferences: null == skyPreferences ? _self.skyPreferences : skyPreferences // ignore: cast_nullable_to_non_nullable
as String,accessibility: null == accessibility ? _self.accessibility : accessibility // ignore: cast_nullable_to_non_nullable
as String,equipmentRestrictions: null == equipmentRestrictions ? _self.equipmentRestrictions : equipmentRestrictions // ignore: cast_nullable_to_non_nullable
as String,
  ));
}

/// Create a copy of ObservationRequirements
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$CoordinatesCopyWith<$Res>? get origin {
    if (_self.origin == null) {
    return null;
  }

  return $CoordinatesCopyWith<$Res>(_self.origin!, (value) {
    return _then(_self.copyWith(origin: value));
  });
}
}


/// @nodoc
mixin _$ObservationLocation {

 Coordinates get coordinates; String? get name; double? get elevationMeters; String? get terrain; String? get access; String? get horizon; String? get photo;
/// Create a copy of ObservationLocation
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ObservationLocationCopyWith<ObservationLocation> get copyWith => _$ObservationLocationCopyWithImpl<ObservationLocation>(this as ObservationLocation, _$identity);

  /// Serializes this ObservationLocation to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ObservationLocation&&(identical(other.coordinates, coordinates) || other.coordinates == coordinates)&&(identical(other.name, name) || other.name == name)&&(identical(other.elevationMeters, elevationMeters) || other.elevationMeters == elevationMeters)&&(identical(other.terrain, terrain) || other.terrain == terrain)&&(identical(other.access, access) || other.access == access)&&(identical(other.horizon, horizon) || other.horizon == horizon)&&(identical(other.photo, photo) || other.photo == photo));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,coordinates,name,elevationMeters,terrain,access,horizon,photo);

@override
String toString() {
  return 'ObservationLocation(coordinates: $coordinates, name: $name, elevationMeters: $elevationMeters, terrain: $terrain, access: $access, horizon: $horizon, photo: $photo)';
}


}

/// @nodoc
abstract mixin class $ObservationLocationCopyWith<$Res>  {
  factory $ObservationLocationCopyWith(ObservationLocation value, $Res Function(ObservationLocation) _then) = _$ObservationLocationCopyWithImpl;
@useResult
$Res call({
 Coordinates coordinates, String? name, double? elevationMeters, String? terrain, String? access, String? horizon, String? photo
});


$CoordinatesCopyWith<$Res> get coordinates;

}
/// @nodoc
class _$ObservationLocationCopyWithImpl<$Res>
    implements $ObservationLocationCopyWith<$Res> {
  _$ObservationLocationCopyWithImpl(this._self, this._then);

  final ObservationLocation _self;
  final $Res Function(ObservationLocation) _then;

/// Create a copy of ObservationLocation
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? coordinates = null,Object? name = freezed,Object? elevationMeters = freezed,Object? terrain = freezed,Object? access = freezed,Object? horizon = freezed,Object? photo = freezed,}) {
  return _then(_self.copyWith(
coordinates: null == coordinates ? _self.coordinates : coordinates // ignore: cast_nullable_to_non_nullable
as Coordinates,name: freezed == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String?,elevationMeters: freezed == elevationMeters ? _self.elevationMeters : elevationMeters // ignore: cast_nullable_to_non_nullable
as double?,terrain: freezed == terrain ? _self.terrain : terrain // ignore: cast_nullable_to_non_nullable
as String?,access: freezed == access ? _self.access : access // ignore: cast_nullable_to_non_nullable
as String?,horizon: freezed == horizon ? _self.horizon : horizon // ignore: cast_nullable_to_non_nullable
as String?,photo: freezed == photo ? _self.photo : photo // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}
/// Create a copy of ObservationLocation
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$CoordinatesCopyWith<$Res> get coordinates {

  return $CoordinatesCopyWith<$Res>(_self.coordinates, (value) {
    return _then(_self.copyWith(coordinates: value));
  });
}
}


/// Adds pattern-matching-related methods to [ObservationLocation].
extension ObservationLocationPatterns on ObservationLocation {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _ObservationLocation value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _ObservationLocation() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _ObservationLocation value)  $default,){
final _that = this;
switch (_that) {
case _ObservationLocation():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _ObservationLocation value)?  $default,){
final _that = this;
switch (_that) {
case _ObservationLocation() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( Coordinates coordinates,  String? name,  double? elevationMeters,  String? terrain,  String? access,  String? horizon,  String? photo)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _ObservationLocation() when $default != null:
return $default(_that.coordinates,_that.name,_that.elevationMeters,_that.terrain,_that.access,_that.horizon,_that.photo);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( Coordinates coordinates,  String? name,  double? elevationMeters,  String? terrain,  String? access,  String? horizon,  String? photo)  $default,) {final _that = this;
switch (_that) {
case _ObservationLocation():
return $default(_that.coordinates,_that.name,_that.elevationMeters,_that.terrain,_that.access,_that.horizon,_that.photo);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( Coordinates coordinates,  String? name,  double? elevationMeters,  String? terrain,  String? access,  String? horizon,  String? photo)?  $default,) {final _that = this;
switch (_that) {
case _ObservationLocation() when $default != null:
return $default(_that.coordinates,_that.name,_that.elevationMeters,_that.terrain,_that.access,_that.horizon,_that.photo);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _ObservationLocation implements ObservationLocation {
  const _ObservationLocation({required this.coordinates, this.name, this.elevationMeters, this.terrain, this.access, this.horizon, this.photo});
  factory _ObservationLocation.fromJson(Map<String, dynamic> json) => _$ObservationLocationFromJson(json);

@override final  Coordinates coordinates;
@override final  String? name;
@override final  double? elevationMeters;
@override final  String? terrain;
@override final  String? access;
@override final  String? horizon;
@override final  String? photo;

/// Create a copy of ObservationLocation
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$ObservationLocationCopyWith<_ObservationLocation> get copyWith => __$ObservationLocationCopyWithImpl<_ObservationLocation>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$ObservationLocationToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _ObservationLocation&&(identical(other.coordinates, coordinates) || other.coordinates == coordinates)&&(identical(other.name, name) || other.name == name)&&(identical(other.elevationMeters, elevationMeters) || other.elevationMeters == elevationMeters)&&(identical(other.terrain, terrain) || other.terrain == terrain)&&(identical(other.access, access) || other.access == access)&&(identical(other.horizon, horizon) || other.horizon == horizon)&&(identical(other.photo, photo) || other.photo == photo));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,coordinates,name,elevationMeters,terrain,access,horizon,photo);

@override
String toString() {
  return 'ObservationLocation(coordinates: $coordinates, name: $name, elevationMeters: $elevationMeters, terrain: $terrain, access: $access, horizon: $horizon, photo: $photo)';
}


}

/// @nodoc
abstract mixin class _$ObservationLocationCopyWith<$Res> implements $ObservationLocationCopyWith<$Res> {
  factory _$ObservationLocationCopyWith(_ObservationLocation value, $Res Function(_ObservationLocation) _then) = __$ObservationLocationCopyWithImpl;
@override @useResult
$Res call({
 Coordinates coordinates, String? name, double? elevationMeters, String? terrain, String? access, String? horizon, String? photo
});


@override $CoordinatesCopyWith<$Res> get coordinates;

}
/// @nodoc
class __$ObservationLocationCopyWithImpl<$Res>
    implements _$ObservationLocationCopyWith<$Res> {
  __$ObservationLocationCopyWithImpl(this._self, this._then);

  final _ObservationLocation _self;
  final $Res Function(_ObservationLocation) _then;

/// Create a copy of ObservationLocation
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? coordinates = null,Object? name = freezed,Object? elevationMeters = freezed,Object? terrain = freezed,Object? access = freezed,Object? horizon = freezed,Object? photo = freezed,}) {
  return _then(_ObservationLocation(
coordinates: null == coordinates ? _self.coordinates : coordinates // ignore: cast_nullable_to_non_nullable
as Coordinates,name: freezed == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String?,elevationMeters: freezed == elevationMeters ? _self.elevationMeters : elevationMeters // ignore: cast_nullable_to_non_nullable
as double?,terrain: freezed == terrain ? _self.terrain : terrain // ignore: cast_nullable_to_non_nullable
as String?,access: freezed == access ? _self.access : access // ignore: cast_nullable_to_non_nullable
as String?,horizon: freezed == horizon ? _self.horizon : horizon // ignore: cast_nullable_to_non_nullable
as String?,photo: freezed == photo ? _self.photo : photo // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

/// Create a copy of ObservationLocation
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$CoordinatesCopyWith<$Res> get coordinates {

  return $CoordinatesCopyWith<$Res>(_self.coordinates, (value) {
    return _then(_self.copyWith(coordinates: value));
  });
}
}


/// @nodoc
mixin _$AtmosphericConditions {

 DataSource get source; DateTime? get updatedAt; String? get summary; int? get cloudPercent; int? get humidityPercent; double? get windKmh; double? get temperatureC; String? get seeing; String? get transparency; int? get moonPercent;
/// Create a copy of AtmosphericConditions
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$AtmosphericConditionsCopyWith<AtmosphericConditions> get copyWith => _$AtmosphericConditionsCopyWithImpl<AtmosphericConditions>(this as AtmosphericConditions, _$identity);

  /// Serializes this AtmosphericConditions to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is AtmosphericConditions&&(identical(other.source, source) || other.source == source)&&(identical(other.updatedAt, updatedAt) || other.updatedAt == updatedAt)&&(identical(other.summary, summary) || other.summary == summary)&&(identical(other.cloudPercent, cloudPercent) || other.cloudPercent == cloudPercent)&&(identical(other.humidityPercent, humidityPercent) || other.humidityPercent == humidityPercent)&&(identical(other.windKmh, windKmh) || other.windKmh == windKmh)&&(identical(other.temperatureC, temperatureC) || other.temperatureC == temperatureC)&&(identical(other.seeing, seeing) || other.seeing == seeing)&&(identical(other.transparency, transparency) || other.transparency == transparency)&&(identical(other.moonPercent, moonPercent) || other.moonPercent == moonPercent));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,source,updatedAt,summary,cloudPercent,humidityPercent,windKmh,temperatureC,seeing,transparency,moonPercent);

@override
String toString() {
  return 'AtmosphericConditions(source: $source, updatedAt: $updatedAt, summary: $summary, cloudPercent: $cloudPercent, humidityPercent: $humidityPercent, windKmh: $windKmh, temperatureC: $temperatureC, seeing: $seeing, transparency: $transparency, moonPercent: $moonPercent)';
}


}

/// @nodoc
abstract mixin class $AtmosphericConditionsCopyWith<$Res>  {
  factory $AtmosphericConditionsCopyWith(AtmosphericConditions value, $Res Function(AtmosphericConditions) _then) = _$AtmosphericConditionsCopyWithImpl;
@useResult
$Res call({
 DataSource source, DateTime? updatedAt, String? summary, int? cloudPercent, int? humidityPercent, double? windKmh, double? temperatureC, String? seeing, String? transparency, int? moonPercent
});




}
/// @nodoc
class _$AtmosphericConditionsCopyWithImpl<$Res>
    implements $AtmosphericConditionsCopyWith<$Res> {
  _$AtmosphericConditionsCopyWithImpl(this._self, this._then);

  final AtmosphericConditions _self;
  final $Res Function(AtmosphericConditions) _then;

/// Create a copy of AtmosphericConditions
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? source = null,Object? updatedAt = freezed,Object? summary = freezed,Object? cloudPercent = freezed,Object? humidityPercent = freezed,Object? windKmh = freezed,Object? temperatureC = freezed,Object? seeing = freezed,Object? transparency = freezed,Object? moonPercent = freezed,}) {
  return _then(_self.copyWith(
source: null == source ? _self.source : source // ignore: cast_nullable_to_non_nullable
as DataSource,updatedAt: freezed == updatedAt ? _self.updatedAt : updatedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,summary: freezed == summary ? _self.summary : summary // ignore: cast_nullable_to_non_nullable
as String?,cloudPercent: freezed == cloudPercent ? _self.cloudPercent : cloudPercent // ignore: cast_nullable_to_non_nullable
as int?,humidityPercent: freezed == humidityPercent ? _self.humidityPercent : humidityPercent // ignore: cast_nullable_to_non_nullable
as int?,windKmh: freezed == windKmh ? _self.windKmh : windKmh // ignore: cast_nullable_to_non_nullable
as double?,temperatureC: freezed == temperatureC ? _self.temperatureC : temperatureC // ignore: cast_nullable_to_non_nullable
as double?,seeing: freezed == seeing ? _self.seeing : seeing // ignore: cast_nullable_to_non_nullable
as String?,transparency: freezed == transparency ? _self.transparency : transparency // ignore: cast_nullable_to_non_nullable
as String?,moonPercent: freezed == moonPercent ? _self.moonPercent : moonPercent // ignore: cast_nullable_to_non_nullable
as int?,
  ));
}

}


/// Adds pattern-matching-related methods to [AtmosphericConditions].
extension AtmosphericConditionsPatterns on AtmosphericConditions {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _AtmosphericConditions value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _AtmosphericConditions() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _AtmosphericConditions value)  $default,){
final _that = this;
switch (_that) {
case _AtmosphericConditions():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _AtmosphericConditions value)?  $default,){
final _that = this;
switch (_that) {
case _AtmosphericConditions() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( DataSource source,  DateTime? updatedAt,  String? summary,  int? cloudPercent,  int? humidityPercent,  double? windKmh,  double? temperatureC,  String? seeing,  String? transparency,  int? moonPercent)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _AtmosphericConditions() when $default != null:
return $default(_that.source,_that.updatedAt,_that.summary,_that.cloudPercent,_that.humidityPercent,_that.windKmh,_that.temperatureC,_that.seeing,_that.transparency,_that.moonPercent);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( DataSource source,  DateTime? updatedAt,  String? summary,  int? cloudPercent,  int? humidityPercent,  double? windKmh,  double? temperatureC,  String? seeing,  String? transparency,  int? moonPercent)  $default,) {final _that = this;
switch (_that) {
case _AtmosphericConditions():
return $default(_that.source,_that.updatedAt,_that.summary,_that.cloudPercent,_that.humidityPercent,_that.windKmh,_that.temperatureC,_that.seeing,_that.transparency,_that.moonPercent);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( DataSource source,  DateTime? updatedAt,  String? summary,  int? cloudPercent,  int? humidityPercent,  double? windKmh,  double? temperatureC,  String? seeing,  String? transparency,  int? moonPercent)?  $default,) {final _that = this;
switch (_that) {
case _AtmosphericConditions() when $default != null:
return $default(_that.source,_that.updatedAt,_that.summary,_that.cloudPercent,_that.humidityPercent,_that.windKmh,_that.temperatureC,_that.seeing,_that.transparency,_that.moonPercent);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _AtmosphericConditions implements AtmosphericConditions {
  const _AtmosphericConditions({this.source = DataSource.demo, this.updatedAt, this.summary, this.cloudPercent, this.humidityPercent, this.windKmh, this.temperatureC, this.seeing, this.transparency, this.moonPercent});
  factory _AtmosphericConditions.fromJson(Map<String, dynamic> json) => _$AtmosphericConditionsFromJson(json);

@override@JsonKey() final  DataSource source;
@override final  DateTime? updatedAt;
@override final  String? summary;
@override final  int? cloudPercent;
@override final  int? humidityPercent;
@override final  double? windKmh;
@override final  double? temperatureC;
@override final  String? seeing;
@override final  String? transparency;
@override final  int? moonPercent;

/// Create a copy of AtmosphericConditions
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$AtmosphericConditionsCopyWith<_AtmosphericConditions> get copyWith => __$AtmosphericConditionsCopyWithImpl<_AtmosphericConditions>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$AtmosphericConditionsToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _AtmosphericConditions&&(identical(other.source, source) || other.source == source)&&(identical(other.updatedAt, updatedAt) || other.updatedAt == updatedAt)&&(identical(other.summary, summary) || other.summary == summary)&&(identical(other.cloudPercent, cloudPercent) || other.cloudPercent == cloudPercent)&&(identical(other.humidityPercent, humidityPercent) || other.humidityPercent == humidityPercent)&&(identical(other.windKmh, windKmh) || other.windKmh == windKmh)&&(identical(other.temperatureC, temperatureC) || other.temperatureC == temperatureC)&&(identical(other.seeing, seeing) || other.seeing == seeing)&&(identical(other.transparency, transparency) || other.transparency == transparency)&&(identical(other.moonPercent, moonPercent) || other.moonPercent == moonPercent));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,source,updatedAt,summary,cloudPercent,humidityPercent,windKmh,temperatureC,seeing,transparency,moonPercent);

@override
String toString() {
  return 'AtmosphericConditions(source: $source, updatedAt: $updatedAt, summary: $summary, cloudPercent: $cloudPercent, humidityPercent: $humidityPercent, windKmh: $windKmh, temperatureC: $temperatureC, seeing: $seeing, transparency: $transparency, moonPercent: $moonPercent)';
}


}

/// @nodoc
abstract mixin class _$AtmosphericConditionsCopyWith<$Res> implements $AtmosphericConditionsCopyWith<$Res> {
  factory _$AtmosphericConditionsCopyWith(_AtmosphericConditions value, $Res Function(_AtmosphericConditions) _then) = __$AtmosphericConditionsCopyWithImpl;
@override @useResult
$Res call({
 DataSource source, DateTime? updatedAt, String? summary, int? cloudPercent, int? humidityPercent, double? windKmh, double? temperatureC, String? seeing, String? transparency, int? moonPercent
});




}
/// @nodoc
class __$AtmosphericConditionsCopyWithImpl<$Res>
    implements _$AtmosphericConditionsCopyWith<$Res> {
  __$AtmosphericConditionsCopyWithImpl(this._self, this._then);

  final _AtmosphericConditions _self;
  final $Res Function(_AtmosphericConditions) _then;

/// Create a copy of AtmosphericConditions
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? source = null,Object? updatedAt = freezed,Object? summary = freezed,Object? cloudPercent = freezed,Object? humidityPercent = freezed,Object? windKmh = freezed,Object? temperatureC = freezed,Object? seeing = freezed,Object? transparency = freezed,Object? moonPercent = freezed,}) {
  return _then(_AtmosphericConditions(
source: null == source ? _self.source : source // ignore: cast_nullable_to_non_nullable
as DataSource,updatedAt: freezed == updatedAt ? _self.updatedAt : updatedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,summary: freezed == summary ? _self.summary : summary // ignore: cast_nullable_to_non_nullable
as String?,cloudPercent: freezed == cloudPercent ? _self.cloudPercent : cloudPercent // ignore: cast_nullable_to_non_nullable
as int?,humidityPercent: freezed == humidityPercent ? _self.humidityPercent : humidityPercent // ignore: cast_nullable_to_non_nullable
as int?,windKmh: freezed == windKmh ? _self.windKmh : windKmh // ignore: cast_nullable_to_non_nullable
as double?,temperatureC: freezed == temperatureC ? _self.temperatureC : temperatureC // ignore: cast_nullable_to_non_nullable
as double?,seeing: freezed == seeing ? _self.seeing : seeing // ignore: cast_nullable_to_non_nullable
as String?,transparency: freezed == transparency ? _self.transparency : transparency // ignore: cast_nullable_to_non_nullable
as String?,moonPercent: freezed == moonPercent ? _self.moonPercent : moonPercent // ignore: cast_nullable_to_non_nullable
as int?,
  ));
}


}


/// @nodoc
mixin _$SkyDarkness {

 DataSource get source; int? get bortle; double? get brightness; String? get lightPollution; String get explanation;
/// Create a copy of SkyDarkness
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SkyDarknessCopyWith<SkyDarkness> get copyWith => _$SkyDarknessCopyWithImpl<SkyDarkness>(this as SkyDarkness, _$identity);

  /// Serializes this SkyDarkness to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is SkyDarkness&&(identical(other.source, source) || other.source == source)&&(identical(other.bortle, bortle) || other.bortle == bortle)&&(identical(other.brightness, brightness) || other.brightness == brightness)&&(identical(other.lightPollution, lightPollution) || other.lightPollution == lightPollution)&&(identical(other.explanation, explanation) || other.explanation == explanation));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,source,bortle,brightness,lightPollution,explanation);

@override
String toString() {
  return 'SkyDarkness(source: $source, bortle: $bortle, brightness: $brightness, lightPollution: $lightPollution, explanation: $explanation)';
}


}

/// @nodoc
abstract mixin class $SkyDarknessCopyWith<$Res>  {
  factory $SkyDarknessCopyWith(SkyDarkness value, $Res Function(SkyDarkness) _then) = _$SkyDarknessCopyWithImpl;
@useResult
$Res call({
 DataSource source, int? bortle, double? brightness, String? lightPollution, String explanation
});




}
/// @nodoc
class _$SkyDarknessCopyWithImpl<$Res>
    implements $SkyDarknessCopyWith<$Res> {
  _$SkyDarknessCopyWithImpl(this._self, this._then);

  final SkyDarkness _self;
  final $Res Function(SkyDarkness) _then;

/// Create a copy of SkyDarkness
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? source = null,Object? bortle = freezed,Object? brightness = freezed,Object? lightPollution = freezed,Object? explanation = null,}) {
  return _then(_self.copyWith(
source: null == source ? _self.source : source // ignore: cast_nullable_to_non_nullable
as DataSource,bortle: freezed == bortle ? _self.bortle : bortle // ignore: cast_nullable_to_non_nullable
as int?,brightness: freezed == brightness ? _self.brightness : brightness // ignore: cast_nullable_to_non_nullable
as double?,lightPollution: freezed == lightPollution ? _self.lightPollution : lightPollution // ignore: cast_nullable_to_non_nullable
as String?,explanation: null == explanation ? _self.explanation : explanation // ignore: cast_nullable_to_non_nullable
as String,
  ));
}

}


/// Adds pattern-matching-related methods to [SkyDarkness].
extension SkyDarknessPatterns on SkyDarkness {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _SkyDarkness value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _SkyDarkness() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _SkyDarkness value)  $default,){
final _that = this;
switch (_that) {
case _SkyDarkness():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _SkyDarkness value)?  $default,){
final _that = this;
switch (_that) {
case _SkyDarkness() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( DataSource source,  int? bortle,  double? brightness,  String? lightPollution,  String explanation)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _SkyDarkness() when $default != null:
return $default(_that.source,_that.bortle,_that.brightness,_that.lightPollution,_that.explanation);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( DataSource source,  int? bortle,  double? brightness,  String? lightPollution,  String explanation)  $default,) {final _that = this;
switch (_that) {
case _SkyDarkness():
return $default(_that.source,_that.bortle,_that.brightness,_that.lightPollution,_that.explanation);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( DataSource source,  int? bortle,  double? brightness,  String? lightPollution,  String explanation)?  $default,) {final _that = this;
switch (_that) {
case _SkyDarkness() when $default != null:
return $default(_that.source,_that.bortle,_that.brightness,_that.lightPollution,_that.explanation);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _SkyDarkness implements SkyDarkness {
  const _SkyDarkness({required this.source, this.bortle, this.brightness, this.lightPollution, required this.explanation});
  factory _SkyDarkness.fromJson(Map<String, dynamic> json) => _$SkyDarknessFromJson(json);

@override final  DataSource source;
@override final  int? bortle;
@override final  double? brightness;
@override final  String? lightPollution;
@override final  String explanation;

/// Create a copy of SkyDarkness
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$SkyDarknessCopyWith<_SkyDarkness> get copyWith => __$SkyDarknessCopyWithImpl<_SkyDarkness>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$SkyDarknessToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _SkyDarkness&&(identical(other.source, source) || other.source == source)&&(identical(other.bortle, bortle) || other.bortle == bortle)&&(identical(other.brightness, brightness) || other.brightness == brightness)&&(identical(other.lightPollution, lightPollution) || other.lightPollution == lightPollution)&&(identical(other.explanation, explanation) || other.explanation == explanation));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,source,bortle,brightness,lightPollution,explanation);

@override
String toString() {
  return 'SkyDarkness(source: $source, bortle: $bortle, brightness: $brightness, lightPollution: $lightPollution, explanation: $explanation)';
}


}

/// @nodoc
abstract mixin class _$SkyDarknessCopyWith<$Res> implements $SkyDarknessCopyWith<$Res> {
  factory _$SkyDarknessCopyWith(_SkyDarkness value, $Res Function(_SkyDarkness) _then) = __$SkyDarknessCopyWithImpl;
@override @useResult
$Res call({
 DataSource source, int? bortle, double? brightness, String? lightPollution, String explanation
});




}
/// @nodoc
class __$SkyDarknessCopyWithImpl<$Res>
    implements _$SkyDarknessCopyWith<$Res> {
  __$SkyDarknessCopyWithImpl(this._self, this._then);

  final _SkyDarkness _self;
  final $Res Function(_SkyDarkness) _then;

/// Create a copy of SkyDarkness
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? source = null,Object? bortle = freezed,Object? brightness = freezed,Object? lightPollution = freezed,Object? explanation = null,}) {
  return _then(_SkyDarkness(
source: null == source ? _self.source : source // ignore: cast_nullable_to_non_nullable
as DataSource,bortle: freezed == bortle ? _self.bortle : bortle // ignore: cast_nullable_to_non_nullable
as int?,brightness: freezed == brightness ? _self.brightness : brightness // ignore: cast_nullable_to_non_nullable
as double?,lightPollution: freezed == lightPollution ? _self.lightPollution : lightPollution // ignore: cast_nullable_to_non_nullable
as String?,explanation: null == explanation ? _self.explanation : explanation // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}


/// @nodoc
mixin _$ScheduledTarget {

 String get targetId; DateTime get start; DateTime get end; Priority get priority; AstronomicalVisibility get visibility; List<String> get equipment; String get advice;
/// Create a copy of ScheduledTarget
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ScheduledTargetCopyWith<ScheduledTarget> get copyWith => _$ScheduledTargetCopyWithImpl<ScheduledTarget>(this as ScheduledTarget, _$identity);

  /// Serializes this ScheduledTarget to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ScheduledTarget&&(identical(other.targetId, targetId) || other.targetId == targetId)&&(identical(other.start, start) || other.start == start)&&(identical(other.end, end) || other.end == end)&&(identical(other.priority, priority) || other.priority == priority)&&(identical(other.visibility, visibility) || other.visibility == visibility)&&const DeepCollectionEquality().equals(other.equipment, equipment)&&(identical(other.advice, advice) || other.advice == advice));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,targetId,start,end,priority,visibility,const DeepCollectionEquality().hash(equipment),advice);

@override
String toString() {
  return 'ScheduledTarget(targetId: $targetId, start: $start, end: $end, priority: $priority, visibility: $visibility, equipment: $equipment, advice: $advice)';
}


}

/// @nodoc
abstract mixin class $ScheduledTargetCopyWith<$Res>  {
  factory $ScheduledTargetCopyWith(ScheduledTarget value, $Res Function(ScheduledTarget) _then) = _$ScheduledTargetCopyWithImpl;
@useResult
$Res call({
 String targetId, DateTime start, DateTime end, Priority priority, AstronomicalVisibility visibility, List<String> equipment, String advice
});


$AstronomicalVisibilityCopyWith<$Res> get visibility;

}
/// @nodoc
class _$ScheduledTargetCopyWithImpl<$Res>
    implements $ScheduledTargetCopyWith<$Res> {
  _$ScheduledTargetCopyWithImpl(this._self, this._then);

  final ScheduledTarget _self;
  final $Res Function(ScheduledTarget) _then;

/// Create a copy of ScheduledTarget
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? targetId = null,Object? start = null,Object? end = null,Object? priority = null,Object? visibility = null,Object? equipment = null,Object? advice = null,}) {
  return _then(_self.copyWith(
targetId: null == targetId ? _self.targetId : targetId // ignore: cast_nullable_to_non_nullable
as String,start: null == start ? _self.start : start // ignore: cast_nullable_to_non_nullable
as DateTime,end: null == end ? _self.end : end // ignore: cast_nullable_to_non_nullable
as DateTime,priority: null == priority ? _self.priority : priority // ignore: cast_nullable_to_non_nullable
as Priority,visibility: null == visibility ? _self.visibility : visibility // ignore: cast_nullable_to_non_nullable
as AstronomicalVisibility,equipment: null == equipment ? _self.equipment : equipment // ignore: cast_nullable_to_non_nullable
as List<String>,advice: null == advice ? _self.advice : advice // ignore: cast_nullable_to_non_nullable
as String,
  ));
}
/// Create a copy of ScheduledTarget
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$AstronomicalVisibilityCopyWith<$Res> get visibility {

  return $AstronomicalVisibilityCopyWith<$Res>(_self.visibility, (value) {
    return _then(_self.copyWith(visibility: value));
  });
}
}


/// Adds pattern-matching-related methods to [ScheduledTarget].
extension ScheduledTargetPatterns on ScheduledTarget {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _ScheduledTarget value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _ScheduledTarget() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _ScheduledTarget value)  $default,){
final _that = this;
switch (_that) {
case _ScheduledTarget():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _ScheduledTarget value)?  $default,){
final _that = this;
switch (_that) {
case _ScheduledTarget() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String targetId,  DateTime start,  DateTime end,  Priority priority,  AstronomicalVisibility visibility,  List<String> equipment,  String advice)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _ScheduledTarget() when $default != null:
return $default(_that.targetId,_that.start,_that.end,_that.priority,_that.visibility,_that.equipment,_that.advice);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String targetId,  DateTime start,  DateTime end,  Priority priority,  AstronomicalVisibility visibility,  List<String> equipment,  String advice)  $default,) {final _that = this;
switch (_that) {
case _ScheduledTarget():
return $default(_that.targetId,_that.start,_that.end,_that.priority,_that.visibility,_that.equipment,_that.advice);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String targetId,  DateTime start,  DateTime end,  Priority priority,  AstronomicalVisibility visibility,  List<String> equipment,  String advice)?  $default,) {final _that = this;
switch (_that) {
case _ScheduledTarget() when $default != null:
return $default(_that.targetId,_that.start,_that.end,_that.priority,_that.visibility,_that.equipment,_that.advice);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _ScheduledTarget implements ScheduledTarget {
  const _ScheduledTarget({required this.targetId, required this.start, required this.end, required this.priority, required this.visibility, final  List<String> equipment = const [], required this.advice}): _equipment = equipment;
  factory _ScheduledTarget.fromJson(Map<String, dynamic> json) => _$ScheduledTargetFromJson(json);

@override final  String targetId;
@override final  DateTime start;
@override final  DateTime end;
@override final  Priority priority;
@override final  AstronomicalVisibility visibility;
 final  List<String> _equipment;
@override@JsonKey() List<String> get equipment {
  if (_equipment is EqualUnmodifiableListView) return _equipment;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_equipment);
}

@override final  String advice;

/// Create a copy of ScheduledTarget
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$ScheduledTargetCopyWith<_ScheduledTarget> get copyWith => __$ScheduledTargetCopyWithImpl<_ScheduledTarget>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$ScheduledTargetToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _ScheduledTarget&&(identical(other.targetId, targetId) || other.targetId == targetId)&&(identical(other.start, start) || other.start == start)&&(identical(other.end, end) || other.end == end)&&(identical(other.priority, priority) || other.priority == priority)&&(identical(other.visibility, visibility) || other.visibility == visibility)&&const DeepCollectionEquality().equals(other._equipment, _equipment)&&(identical(other.advice, advice) || other.advice == advice));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,targetId,start,end,priority,visibility,const DeepCollectionEquality().hash(_equipment),advice);

@override
String toString() {
  return 'ScheduledTarget(targetId: $targetId, start: $start, end: $end, priority: $priority, visibility: $visibility, equipment: $equipment, advice: $advice)';
}


}

/// @nodoc
abstract mixin class _$ScheduledTargetCopyWith<$Res> implements $ScheduledTargetCopyWith<$Res> {
  factory _$ScheduledTargetCopyWith(_ScheduledTarget value, $Res Function(_ScheduledTarget) _then) = __$ScheduledTargetCopyWithImpl;
@override @useResult
$Res call({
 String targetId, DateTime start, DateTime end, Priority priority, AstronomicalVisibility visibility, List<String> equipment, String advice
});


@override $AstronomicalVisibilityCopyWith<$Res> get visibility;

}
/// @nodoc
class __$ScheduledTargetCopyWithImpl<$Res>
    implements _$ScheduledTargetCopyWith<$Res> {
  __$ScheduledTargetCopyWithImpl(this._self, this._then);

  final _ScheduledTarget _self;
  final $Res Function(_ScheduledTarget) _then;

/// Create a copy of ScheduledTarget
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? targetId = null,Object? start = null,Object? end = null,Object? priority = null,Object? visibility = null,Object? equipment = null,Object? advice = null,}) {
  return _then(_ScheduledTarget(
targetId: null == targetId ? _self.targetId : targetId // ignore: cast_nullable_to_non_nullable
as String,start: null == start ? _self.start : start // ignore: cast_nullable_to_non_nullable
as DateTime,end: null == end ? _self.end : end // ignore: cast_nullable_to_non_nullable
as DateTime,priority: null == priority ? _self.priority : priority // ignore: cast_nullable_to_non_nullable
as Priority,visibility: null == visibility ? _self.visibility : visibility // ignore: cast_nullable_to_non_nullable
as AstronomicalVisibility,equipment: null == equipment ? _self._equipment : equipment // ignore: cast_nullable_to_non_nullable
as List<String>,advice: null == advice ? _self.advice : advice // ignore: cast_nullable_to_non_nullable
as String,
  ));
}

/// Create a copy of ScheduledTarget
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$AstronomicalVisibilityCopyWith<$Res> get visibility {

  return $AstronomicalVisibilityCopyWith<$Res>(_self.visibility, (value) {
    return _then(_self.copyWith(visibility: value));
  });
}
}


/// @nodoc
mixin _$PreliminaryObservationSchedule {

 List<ScheduledTarget> get targets; int get requestedCount;
/// Create a copy of PreliminaryObservationSchedule
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$PreliminaryObservationScheduleCopyWith<PreliminaryObservationSchedule> get copyWith => _$PreliminaryObservationScheduleCopyWithImpl<PreliminaryObservationSchedule>(this as PreliminaryObservationSchedule, _$identity);

  /// Serializes this PreliminaryObservationSchedule to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is PreliminaryObservationSchedule&&const DeepCollectionEquality().equals(other.targets, targets)&&(identical(other.requestedCount, requestedCount) || other.requestedCount == requestedCount));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,const DeepCollectionEquality().hash(targets),requestedCount);

@override
String toString() {
  return 'PreliminaryObservationSchedule(targets: $targets, requestedCount: $requestedCount)';
}


}

/// @nodoc
abstract mixin class $PreliminaryObservationScheduleCopyWith<$Res>  {
  factory $PreliminaryObservationScheduleCopyWith(PreliminaryObservationSchedule value, $Res Function(PreliminaryObservationSchedule) _then) = _$PreliminaryObservationScheduleCopyWithImpl;
@useResult
$Res call({
 List<ScheduledTarget> targets, int requestedCount
});




}
/// @nodoc
class _$PreliminaryObservationScheduleCopyWithImpl<$Res>
    implements $PreliminaryObservationScheduleCopyWith<$Res> {
  _$PreliminaryObservationScheduleCopyWithImpl(this._self, this._then);

  final PreliminaryObservationSchedule _self;
  final $Res Function(PreliminaryObservationSchedule) _then;

/// Create a copy of PreliminaryObservationSchedule
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? targets = null,Object? requestedCount = null,}) {
  return _then(_self.copyWith(
targets: null == targets ? _self.targets : targets // ignore: cast_nullable_to_non_nullable
as List<ScheduledTarget>,requestedCount: null == requestedCount ? _self.requestedCount : requestedCount // ignore: cast_nullable_to_non_nullable
as int,
  ));
}

}


/// Adds pattern-matching-related methods to [PreliminaryObservationSchedule].
extension PreliminaryObservationSchedulePatterns on PreliminaryObservationSchedule {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _PreliminaryObservationSchedule value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _PreliminaryObservationSchedule() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _PreliminaryObservationSchedule value)  $default,){
final _that = this;
switch (_that) {
case _PreliminaryObservationSchedule():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _PreliminaryObservationSchedule value)?  $default,){
final _that = this;
switch (_that) {
case _PreliminaryObservationSchedule() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( List<ScheduledTarget> targets,  int requestedCount)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _PreliminaryObservationSchedule() when $default != null:
return $default(_that.targets,_that.requestedCount);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( List<ScheduledTarget> targets,  int requestedCount)  $default,) {final _that = this;
switch (_that) {
case _PreliminaryObservationSchedule():
return $default(_that.targets,_that.requestedCount);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( List<ScheduledTarget> targets,  int requestedCount)?  $default,) {final _that = this;
switch (_that) {
case _PreliminaryObservationSchedule() when $default != null:
return $default(_that.targets,_that.requestedCount);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _PreliminaryObservationSchedule implements PreliminaryObservationSchedule {
  const _PreliminaryObservationSchedule({final  List<ScheduledTarget> targets = const [], required this.requestedCount}): _targets = targets;
  factory _PreliminaryObservationSchedule.fromJson(Map<String, dynamic> json) => _$PreliminaryObservationScheduleFromJson(json);

 final  List<ScheduledTarget> _targets;
@override@JsonKey() List<ScheduledTarget> get targets {
  if (_targets is EqualUnmodifiableListView) return _targets;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_targets);
}

@override final  int requestedCount;

/// Create a copy of PreliminaryObservationSchedule
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$PreliminaryObservationScheduleCopyWith<_PreliminaryObservationSchedule> get copyWith => __$PreliminaryObservationScheduleCopyWithImpl<_PreliminaryObservationSchedule>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$PreliminaryObservationScheduleToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _PreliminaryObservationSchedule&&const DeepCollectionEquality().equals(other._targets, _targets)&&(identical(other.requestedCount, requestedCount) || other.requestedCount == requestedCount));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,const DeepCollectionEquality().hash(_targets),requestedCount);

@override
String toString() {
  return 'PreliminaryObservationSchedule(targets: $targets, requestedCount: $requestedCount)';
}


}

/// @nodoc
abstract mixin class _$PreliminaryObservationScheduleCopyWith<$Res> implements $PreliminaryObservationScheduleCopyWith<$Res> {
  factory _$PreliminaryObservationScheduleCopyWith(_PreliminaryObservationSchedule value, $Res Function(_PreliminaryObservationSchedule) _then) = __$PreliminaryObservationScheduleCopyWithImpl;
@override @useResult
$Res call({
 List<ScheduledTarget> targets, int requestedCount
});




}
/// @nodoc
class __$PreliminaryObservationScheduleCopyWithImpl<$Res>
    implements _$PreliminaryObservationScheduleCopyWith<$Res> {
  __$PreliminaryObservationScheduleCopyWithImpl(this._self, this._then);

  final _PreliminaryObservationSchedule _self;
  final $Res Function(_PreliminaryObservationSchedule) _then;

/// Create a copy of PreliminaryObservationSchedule
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? targets = null,Object? requestedCount = null,}) {
  return _then(_PreliminaryObservationSchedule(
targets: null == targets ? _self._targets : targets // ignore: cast_nullable_to_non_nullable
as List<ScheduledTarget>,requestedCount: null == requestedCount ? _self.requestedCount : requestedCount // ignore: cast_nullable_to_non_nullable
as int,
  ));
}


}


/// @nodoc
mixin _$LocationEvaluation {

 ObservationLocation get location; AtmosphericConditions get atmosphere; SkyDarkness get darkness;
/// Create a copy of LocationEvaluation
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$LocationEvaluationCopyWith<LocationEvaluation> get copyWith => _$LocationEvaluationCopyWithImpl<LocationEvaluation>(this as LocationEvaluation, _$identity);

  /// Serializes this LocationEvaluation to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is LocationEvaluation&&(identical(other.location, location) || other.location == location)&&(identical(other.atmosphere, atmosphere) || other.atmosphere == atmosphere)&&(identical(other.darkness, darkness) || other.darkness == darkness));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,location,atmosphere,darkness);

@override
String toString() {
  return 'LocationEvaluation(location: $location, atmosphere: $atmosphere, darkness: $darkness)';
}


}

/// @nodoc
abstract mixin class $LocationEvaluationCopyWith<$Res>  {
  factory $LocationEvaluationCopyWith(LocationEvaluation value, $Res Function(LocationEvaluation) _then) = _$LocationEvaluationCopyWithImpl;
@useResult
$Res call({
 ObservationLocation location, AtmosphericConditions atmosphere, SkyDarkness darkness
});


$ObservationLocationCopyWith<$Res> get location;$AtmosphericConditionsCopyWith<$Res> get atmosphere;$SkyDarknessCopyWith<$Res> get darkness;

}
/// @nodoc
class _$LocationEvaluationCopyWithImpl<$Res>
    implements $LocationEvaluationCopyWith<$Res> {
  _$LocationEvaluationCopyWithImpl(this._self, this._then);

  final LocationEvaluation _self;
  final $Res Function(LocationEvaluation) _then;

/// Create a copy of LocationEvaluation
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? location = null,Object? atmosphere = null,Object? darkness = null,}) {
  return _then(_self.copyWith(
location: null == location ? _self.location : location // ignore: cast_nullable_to_non_nullable
as ObservationLocation,atmosphere: null == atmosphere ? _self.atmosphere : atmosphere // ignore: cast_nullable_to_non_nullable
as AtmosphericConditions,darkness: null == darkness ? _self.darkness : darkness // ignore: cast_nullable_to_non_nullable
as SkyDarkness,
  ));
}
/// Create a copy of LocationEvaluation
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$ObservationLocationCopyWith<$Res> get location {

  return $ObservationLocationCopyWith<$Res>(_self.location, (value) {
    return _then(_self.copyWith(location: value));
  });
}/// Create a copy of LocationEvaluation
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$AtmosphericConditionsCopyWith<$Res> get atmosphere {

  return $AtmosphericConditionsCopyWith<$Res>(_self.atmosphere, (value) {
    return _then(_self.copyWith(atmosphere: value));
  });
}/// Create a copy of LocationEvaluation
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$SkyDarknessCopyWith<$Res> get darkness {

  return $SkyDarknessCopyWith<$Res>(_self.darkness, (value) {
    return _then(_self.copyWith(darkness: value));
  });
}
}


/// Adds pattern-matching-related methods to [LocationEvaluation].
extension LocationEvaluationPatterns on LocationEvaluation {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _LocationEvaluation value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _LocationEvaluation() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _LocationEvaluation value)  $default,){
final _that = this;
switch (_that) {
case _LocationEvaluation():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _LocationEvaluation value)?  $default,){
final _that = this;
switch (_that) {
case _LocationEvaluation() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( ObservationLocation location,  AtmosphericConditions atmosphere,  SkyDarkness darkness)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _LocationEvaluation() when $default != null:
return $default(_that.location,_that.atmosphere,_that.darkness);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( ObservationLocation location,  AtmosphericConditions atmosphere,  SkyDarkness darkness)  $default,) {final _that = this;
switch (_that) {
case _LocationEvaluation():
return $default(_that.location,_that.atmosphere,_that.darkness);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( ObservationLocation location,  AtmosphericConditions atmosphere,  SkyDarkness darkness)?  $default,) {final _that = this;
switch (_that) {
case _LocationEvaluation() when $default != null:
return $default(_that.location,_that.atmosphere,_that.darkness);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _LocationEvaluation implements LocationEvaluation {
  const _LocationEvaluation({required this.location, required this.atmosphere, required this.darkness});
  factory _LocationEvaluation.fromJson(Map<String, dynamic> json) => _$LocationEvaluationFromJson(json);

@override final  ObservationLocation location;
@override final  AtmosphericConditions atmosphere;
@override final  SkyDarkness darkness;

/// Create a copy of LocationEvaluation
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$LocationEvaluationCopyWith<_LocationEvaluation> get copyWith => __$LocationEvaluationCopyWithImpl<_LocationEvaluation>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$LocationEvaluationToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _LocationEvaluation&&(identical(other.location, location) || other.location == location)&&(identical(other.atmosphere, atmosphere) || other.atmosphere == atmosphere)&&(identical(other.darkness, darkness) || other.darkness == darkness));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,location,atmosphere,darkness);

@override
String toString() {
  return 'LocationEvaluation(location: $location, atmosphere: $atmosphere, darkness: $darkness)';
}


}

/// @nodoc
abstract mixin class _$LocationEvaluationCopyWith<$Res> implements $LocationEvaluationCopyWith<$Res> {
  factory _$LocationEvaluationCopyWith(_LocationEvaluation value, $Res Function(_LocationEvaluation) _then) = __$LocationEvaluationCopyWithImpl;
@override @useResult
$Res call({
 ObservationLocation location, AtmosphericConditions atmosphere, SkyDarkness darkness
});


@override $ObservationLocationCopyWith<$Res> get location;@override $AtmosphericConditionsCopyWith<$Res> get atmosphere;@override $SkyDarknessCopyWith<$Res> get darkness;

}
/// @nodoc
class __$LocationEvaluationCopyWithImpl<$Res>
    implements _$LocationEvaluationCopyWith<$Res> {
  __$LocationEvaluationCopyWithImpl(this._self, this._then);

  final _LocationEvaluation _self;
  final $Res Function(_LocationEvaluation) _then;

/// Create a copy of LocationEvaluation
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? location = null,Object? atmosphere = null,Object? darkness = null,}) {
  return _then(_LocationEvaluation(
location: null == location ? _self.location : location // ignore: cast_nullable_to_non_nullable
as ObservationLocation,atmosphere: null == atmosphere ? _self.atmosphere : atmosphere // ignore: cast_nullable_to_non_nullable
as AtmosphericConditions,darkness: null == darkness ? _self.darkness : darkness // ignore: cast_nullable_to_non_nullable
as SkyDarkness,
  ));
}

/// Create a copy of LocationEvaluation
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$ObservationLocationCopyWith<$Res> get location {

  return $ObservationLocationCopyWith<$Res>(_self.location, (value) {
    return _then(_self.copyWith(location: value));
  });
}/// Create a copy of LocationEvaluation
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$AtmosphericConditionsCopyWith<$Res> get atmosphere {

  return $AtmosphericConditionsCopyWith<$Res>(_self.atmosphere, (value) {
    return _then(_self.copyWith(atmosphere: value));
  });
}/// Create a copy of LocationEvaluation
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$SkyDarknessCopyWith<$Res> get darkness {

  return $SkyDarknessCopyWith<$Res>(_self.darkness, (value) {
    return _then(_self.copyWith(darkness: value));
  });
}
}


/// @nodoc
mixin _$CandidateLocation {

 LocationEvaluation get evaluation; PreliminaryObservationSchedule get schedule; double? get distanceKm; int? get score; SuitabilityAssessment? get assessment; List<String> get advantages; List<String> get drawbacks;
/// Create a copy of CandidateLocation
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$CandidateLocationCopyWith<CandidateLocation> get copyWith => _$CandidateLocationCopyWithImpl<CandidateLocation>(this as CandidateLocation, _$identity);

  /// Serializes this CandidateLocation to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is CandidateLocation&&(identical(other.evaluation, evaluation) || other.evaluation == evaluation)&&(identical(other.schedule, schedule) || other.schedule == schedule)&&(identical(other.distanceKm, distanceKm) || other.distanceKm == distanceKm)&&(identical(other.score, score) || other.score == score)&&(identical(other.assessment, assessment) || other.assessment == assessment)&&const DeepCollectionEquality().equals(other.advantages, advantages)&&const DeepCollectionEquality().equals(other.drawbacks, drawbacks));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,evaluation,schedule,distanceKm,score,assessment,const DeepCollectionEquality().hash(advantages),const DeepCollectionEquality().hash(drawbacks));

@override
String toString() {
  return 'CandidateLocation(evaluation: $evaluation, schedule: $schedule, distanceKm: $distanceKm, score: $score, assessment: $assessment, advantages: $advantages, drawbacks: $drawbacks)';
}


}

/// @nodoc
abstract mixin class $CandidateLocationCopyWith<$Res>  {
  factory $CandidateLocationCopyWith(CandidateLocation value, $Res Function(CandidateLocation) _then) = _$CandidateLocationCopyWithImpl;
@useResult
$Res call({
 LocationEvaluation evaluation, PreliminaryObservationSchedule schedule, double? distanceKm, int? score, SuitabilityAssessment? assessment, List<String> advantages, List<String> drawbacks
});


$LocationEvaluationCopyWith<$Res> get evaluation;$PreliminaryObservationScheduleCopyWith<$Res> get schedule;$SuitabilityAssessmentCopyWith<$Res>? get assessment;

}
/// @nodoc
class _$CandidateLocationCopyWithImpl<$Res>
    implements $CandidateLocationCopyWith<$Res> {
  _$CandidateLocationCopyWithImpl(this._self, this._then);

  final CandidateLocation _self;
  final $Res Function(CandidateLocation) _then;

/// Create a copy of CandidateLocation
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? evaluation = null,Object? schedule = null,Object? distanceKm = freezed,Object? score = freezed,Object? assessment = freezed,Object? advantages = null,Object? drawbacks = null,}) {
  return _then(_self.copyWith(
evaluation: null == evaluation ? _self.evaluation : evaluation // ignore: cast_nullable_to_non_nullable
as LocationEvaluation,schedule: null == schedule ? _self.schedule : schedule // ignore: cast_nullable_to_non_nullable
as PreliminaryObservationSchedule,distanceKm: freezed == distanceKm ? _self.distanceKm : distanceKm // ignore: cast_nullable_to_non_nullable
as double?,score: freezed == score ? _self.score : score // ignore: cast_nullable_to_non_nullable
as int?,assessment: freezed == assessment ? _self.assessment : assessment // ignore: cast_nullable_to_non_nullable
as SuitabilityAssessment?,advantages: null == advantages ? _self.advantages : advantages // ignore: cast_nullable_to_non_nullable
as List<String>,drawbacks: null == drawbacks ? _self.drawbacks : drawbacks // ignore: cast_nullable_to_non_nullable
as List<String>,
  ));
}
/// Create a copy of CandidateLocation
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$LocationEvaluationCopyWith<$Res> get evaluation {

  return $LocationEvaluationCopyWith<$Res>(_self.evaluation, (value) {
    return _then(_self.copyWith(evaluation: value));
  });
}/// Create a copy of CandidateLocation
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$PreliminaryObservationScheduleCopyWith<$Res> get schedule {

  return $PreliminaryObservationScheduleCopyWith<$Res>(_self.schedule, (value) {
    return _then(_self.copyWith(schedule: value));
  });
}/// Create a copy of CandidateLocation
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$SuitabilityAssessmentCopyWith<$Res>? get assessment {
    if (_self.assessment == null) {
    return null;
  }

  return $SuitabilityAssessmentCopyWith<$Res>(_self.assessment!, (value) {
    return _then(_self.copyWith(assessment: value));
  });
}
}


/// Adds pattern-matching-related methods to [CandidateLocation].
extension CandidateLocationPatterns on CandidateLocation {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _CandidateLocation value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _CandidateLocation() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _CandidateLocation value)  $default,){
final _that = this;
switch (_that) {
case _CandidateLocation():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _CandidateLocation value)?  $default,){
final _that = this;
switch (_that) {
case _CandidateLocation() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( LocationEvaluation evaluation,  PreliminaryObservationSchedule schedule,  double? distanceKm,  int? score,  SuitabilityAssessment? assessment,  List<String> advantages,  List<String> drawbacks)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _CandidateLocation() when $default != null:
return $default(_that.evaluation,_that.schedule,_that.distanceKm,_that.score,_that.assessment,_that.advantages,_that.drawbacks);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( LocationEvaluation evaluation,  PreliminaryObservationSchedule schedule,  double? distanceKm,  int? score,  SuitabilityAssessment? assessment,  List<String> advantages,  List<String> drawbacks)  $default,) {final _that = this;
switch (_that) {
case _CandidateLocation():
return $default(_that.evaluation,_that.schedule,_that.distanceKm,_that.score,_that.assessment,_that.advantages,_that.drawbacks);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( LocationEvaluation evaluation,  PreliminaryObservationSchedule schedule,  double? distanceKm,  int? score,  SuitabilityAssessment? assessment,  List<String> advantages,  List<String> drawbacks)?  $default,) {final _that = this;
switch (_that) {
case _CandidateLocation() when $default != null:
return $default(_that.evaluation,_that.schedule,_that.distanceKm,_that.score,_that.assessment,_that.advantages,_that.drawbacks);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _CandidateLocation implements CandidateLocation {
  const _CandidateLocation({required this.evaluation, required this.schedule, this.distanceKm, this.score, this.assessment, final  List<String> advantages = const [], final  List<String> drawbacks = const []}): _advantages = advantages,_drawbacks = drawbacks;
  factory _CandidateLocation.fromJson(Map<String, dynamic> json) => _$CandidateLocationFromJson(json);

@override final  LocationEvaluation evaluation;
@override final  PreliminaryObservationSchedule schedule;
@override final  double? distanceKm;
@override final  int? score;
@override final  SuitabilityAssessment? assessment;
 final  List<String> _advantages;
@override@JsonKey() List<String> get advantages {
  if (_advantages is EqualUnmodifiableListView) return _advantages;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_advantages);
}

 final  List<String> _drawbacks;
@override@JsonKey() List<String> get drawbacks {
  if (_drawbacks is EqualUnmodifiableListView) return _drawbacks;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_drawbacks);
}


/// Create a copy of CandidateLocation
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$CandidateLocationCopyWith<_CandidateLocation> get copyWith => __$CandidateLocationCopyWithImpl<_CandidateLocation>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$CandidateLocationToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _CandidateLocation&&(identical(other.evaluation, evaluation) || other.evaluation == evaluation)&&(identical(other.schedule, schedule) || other.schedule == schedule)&&(identical(other.distanceKm, distanceKm) || other.distanceKm == distanceKm)&&(identical(other.score, score) || other.score == score)&&(identical(other.assessment, assessment) || other.assessment == assessment)&&const DeepCollectionEquality().equals(other._advantages, _advantages)&&const DeepCollectionEquality().equals(other._drawbacks, _drawbacks));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,evaluation,schedule,distanceKm,score,assessment,const DeepCollectionEquality().hash(_advantages),const DeepCollectionEquality().hash(_drawbacks));

@override
String toString() {
  return 'CandidateLocation(evaluation: $evaluation, schedule: $schedule, distanceKm: $distanceKm, score: $score, assessment: $assessment, advantages: $advantages, drawbacks: $drawbacks)';
}


}

/// @nodoc
abstract mixin class _$CandidateLocationCopyWith<$Res> implements $CandidateLocationCopyWith<$Res> {
  factory _$CandidateLocationCopyWith(_CandidateLocation value, $Res Function(_CandidateLocation) _then) = __$CandidateLocationCopyWithImpl;
@override @useResult
$Res call({
 LocationEvaluation evaluation, PreliminaryObservationSchedule schedule, double? distanceKm, int? score, SuitabilityAssessment? assessment, List<String> advantages, List<String> drawbacks
});


@override $LocationEvaluationCopyWith<$Res> get evaluation;@override $PreliminaryObservationScheduleCopyWith<$Res> get schedule;@override $SuitabilityAssessmentCopyWith<$Res>? get assessment;

}
/// @nodoc
class __$CandidateLocationCopyWithImpl<$Res>
    implements _$CandidateLocationCopyWith<$Res> {
  __$CandidateLocationCopyWithImpl(this._self, this._then);

  final _CandidateLocation _self;
  final $Res Function(_CandidateLocation) _then;

/// Create a copy of CandidateLocation
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? evaluation = null,Object? schedule = null,Object? distanceKm = freezed,Object? score = freezed,Object? assessment = freezed,Object? advantages = null,Object? drawbacks = null,}) {
  return _then(_CandidateLocation(
evaluation: null == evaluation ? _self.evaluation : evaluation // ignore: cast_nullable_to_non_nullable
as LocationEvaluation,schedule: null == schedule ? _self.schedule : schedule // ignore: cast_nullable_to_non_nullable
as PreliminaryObservationSchedule,distanceKm: freezed == distanceKm ? _self.distanceKm : distanceKm // ignore: cast_nullable_to_non_nullable
as double?,score: freezed == score ? _self.score : score // ignore: cast_nullable_to_non_nullable
as int?,assessment: freezed == assessment ? _self.assessment : assessment // ignore: cast_nullable_to_non_nullable
as SuitabilityAssessment?,advantages: null == advantages ? _self._advantages : advantages // ignore: cast_nullable_to_non_nullable
as List<String>,drawbacks: null == drawbacks ? _self._drawbacks : drawbacks // ignore: cast_nullable_to_non_nullable
as List<String>,
  ));
}

/// Create a copy of CandidateLocation
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$LocationEvaluationCopyWith<$Res> get evaluation {

  return $LocationEvaluationCopyWith<$Res>(_self.evaluation, (value) {
    return _then(_self.copyWith(evaluation: value));
  });
}/// Create a copy of CandidateLocation
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$PreliminaryObservationScheduleCopyWith<$Res> get schedule {

  return $PreliminaryObservationScheduleCopyWith<$Res>(_self.schedule, (value) {
    return _then(_self.copyWith(schedule: value));
  });
}/// Create a copy of CandidateLocation
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$SuitabilityAssessmentCopyWith<$Res>? get assessment {
    if (_self.assessment == null) {
    return null;
  }

  return $SuitabilityAssessmentCopyWith<$Res>(_self.assessment!, (value) {
    return _then(_self.copyWith(assessment: value));
  });
}
}


/// @nodoc
mixin _$LocationRecommendation {

 Coordinates get origin; LocationMode get mode; List<CandidateLocation> get candidates;
/// Create a copy of LocationRecommendation
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$LocationRecommendationCopyWith<LocationRecommendation> get copyWith => _$LocationRecommendationCopyWithImpl<LocationRecommendation>(this as LocationRecommendation, _$identity);

  /// Serializes this LocationRecommendation to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is LocationRecommendation&&(identical(other.origin, origin) || other.origin == origin)&&(identical(other.mode, mode) || other.mode == mode)&&const DeepCollectionEquality().equals(other.candidates, candidates));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,origin,mode,const DeepCollectionEquality().hash(candidates));

@override
String toString() {
  return 'LocationRecommendation(origin: $origin, mode: $mode, candidates: $candidates)';
}


}

/// @nodoc
abstract mixin class $LocationRecommendationCopyWith<$Res>  {
  factory $LocationRecommendationCopyWith(LocationRecommendation value, $Res Function(LocationRecommendation) _then) = _$LocationRecommendationCopyWithImpl;
@useResult
$Res call({
 Coordinates origin, LocationMode mode, List<CandidateLocation> candidates
});


$CoordinatesCopyWith<$Res> get origin;

}
/// @nodoc
class _$LocationRecommendationCopyWithImpl<$Res>
    implements $LocationRecommendationCopyWith<$Res> {
  _$LocationRecommendationCopyWithImpl(this._self, this._then);

  final LocationRecommendation _self;
  final $Res Function(LocationRecommendation) _then;

/// Create a copy of LocationRecommendation
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? origin = null,Object? mode = null,Object? candidates = null,}) {
  return _then(_self.copyWith(
origin: null == origin ? _self.origin : origin // ignore: cast_nullable_to_non_nullable
as Coordinates,mode: null == mode ? _self.mode : mode // ignore: cast_nullable_to_non_nullable
as LocationMode,candidates: null == candidates ? _self.candidates : candidates // ignore: cast_nullable_to_non_nullable
as List<CandidateLocation>,
  ));
}
/// Create a copy of LocationRecommendation
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$CoordinatesCopyWith<$Res> get origin {

  return $CoordinatesCopyWith<$Res>(_self.origin, (value) {
    return _then(_self.copyWith(origin: value));
  });
}
}


/// Adds pattern-matching-related methods to [LocationRecommendation].
extension LocationRecommendationPatterns on LocationRecommendation {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _LocationRecommendation value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _LocationRecommendation() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _LocationRecommendation value)  $default,){
final _that = this;
switch (_that) {
case _LocationRecommendation():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _LocationRecommendation value)?  $default,){
final _that = this;
switch (_that) {
case _LocationRecommendation() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( Coordinates origin,  LocationMode mode,  List<CandidateLocation> candidates)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _LocationRecommendation() when $default != null:
return $default(_that.origin,_that.mode,_that.candidates);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( Coordinates origin,  LocationMode mode,  List<CandidateLocation> candidates)  $default,) {final _that = this;
switch (_that) {
case _LocationRecommendation():
return $default(_that.origin,_that.mode,_that.candidates);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( Coordinates origin,  LocationMode mode,  List<CandidateLocation> candidates)?  $default,) {final _that = this;
switch (_that) {
case _LocationRecommendation() when $default != null:
return $default(_that.origin,_that.mode,_that.candidates);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _LocationRecommendation implements LocationRecommendation {
  const _LocationRecommendation({required this.origin, required this.mode, required final  List<CandidateLocation> candidates}): _candidates = candidates;
  factory _LocationRecommendation.fromJson(Map<String, dynamic> json) => _$LocationRecommendationFromJson(json);

@override final  Coordinates origin;
@override final  LocationMode mode;
 final  List<CandidateLocation> _candidates;
@override List<CandidateLocation> get candidates {
  if (_candidates is EqualUnmodifiableListView) return _candidates;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_candidates);
}


/// Create a copy of LocationRecommendation
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$LocationRecommendationCopyWith<_LocationRecommendation> get copyWith => __$LocationRecommendationCopyWithImpl<_LocationRecommendation>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$LocationRecommendationToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _LocationRecommendation&&(identical(other.origin, origin) || other.origin == origin)&&(identical(other.mode, mode) || other.mode == mode)&&const DeepCollectionEquality().equals(other._candidates, _candidates));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,origin,mode,const DeepCollectionEquality().hash(_candidates));

@override
String toString() {
  return 'LocationRecommendation(origin: $origin, mode: $mode, candidates: $candidates)';
}


}

/// @nodoc
abstract mixin class _$LocationRecommendationCopyWith<$Res> implements $LocationRecommendationCopyWith<$Res> {
  factory _$LocationRecommendationCopyWith(_LocationRecommendation value, $Res Function(_LocationRecommendation) _then) = __$LocationRecommendationCopyWithImpl;
@override @useResult
$Res call({
 Coordinates origin, LocationMode mode, List<CandidateLocation> candidates
});


@override $CoordinatesCopyWith<$Res> get origin;

}
/// @nodoc
class __$LocationRecommendationCopyWithImpl<$Res>
    implements _$LocationRecommendationCopyWith<$Res> {
  __$LocationRecommendationCopyWithImpl(this._self, this._then);

  final _LocationRecommendation _self;
  final $Res Function(_LocationRecommendation) _then;

/// Create a copy of LocationRecommendation
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? origin = null,Object? mode = null,Object? candidates = null,}) {
  return _then(_LocationRecommendation(
origin: null == origin ? _self.origin : origin // ignore: cast_nullable_to_non_nullable
as Coordinates,mode: null == mode ? _self.mode : mode // ignore: cast_nullable_to_non_nullable
as LocationMode,candidates: null == candidates ? _self._candidates : candidates // ignore: cast_nullable_to_non_nullable
as List<CandidateLocation>,
  ));
}

/// Create a copy of LocationRecommendation
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$CoordinatesCopyWith<$Res> get origin {

  return $CoordinatesCopyWith<$Res>(_self.origin, (value) {
    return _then(_self.copyWith(origin: value));
  });
}
}


/// @nodoc
mixin _$ScheduleVersion {

 int get number; DateTime get createdAt; String get reason; List<ScheduledTarget> get targets; List<String> get affectedTargetIds;
/// Create a copy of ScheduleVersion
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ScheduleVersionCopyWith<ScheduleVersion> get copyWith => _$ScheduleVersionCopyWithImpl<ScheduleVersion>(this as ScheduleVersion, _$identity);

  /// Serializes this ScheduleVersion to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ScheduleVersion&&(identical(other.number, number) || other.number == number)&&(identical(other.createdAt, createdAt) || other.createdAt == createdAt)&&(identical(other.reason, reason) || other.reason == reason)&&const DeepCollectionEquality().equals(other.targets, targets)&&const DeepCollectionEquality().equals(other.affectedTargetIds, affectedTargetIds));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,number,createdAt,reason,const DeepCollectionEquality().hash(targets),const DeepCollectionEquality().hash(affectedTargetIds));

@override
String toString() {
  return 'ScheduleVersion(number: $number, createdAt: $createdAt, reason: $reason, targets: $targets, affectedTargetIds: $affectedTargetIds)';
}


}

/// @nodoc
abstract mixin class $ScheduleVersionCopyWith<$Res>  {
  factory $ScheduleVersionCopyWith(ScheduleVersion value, $Res Function(ScheduleVersion) _then) = _$ScheduleVersionCopyWithImpl;
@useResult
$Res call({
 int number, DateTime createdAt, String reason, List<ScheduledTarget> targets, List<String> affectedTargetIds
});




}
/// @nodoc
class _$ScheduleVersionCopyWithImpl<$Res>
    implements $ScheduleVersionCopyWith<$Res> {
  _$ScheduleVersionCopyWithImpl(this._self, this._then);

  final ScheduleVersion _self;
  final $Res Function(ScheduleVersion) _then;

/// Create a copy of ScheduleVersion
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? number = null,Object? createdAt = null,Object? reason = null,Object? targets = null,Object? affectedTargetIds = null,}) {
  return _then(_self.copyWith(
number: null == number ? _self.number : number // ignore: cast_nullable_to_non_nullable
as int,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime,reason: null == reason ? _self.reason : reason // ignore: cast_nullable_to_non_nullable
as String,targets: null == targets ? _self.targets : targets // ignore: cast_nullable_to_non_nullable
as List<ScheduledTarget>,affectedTargetIds: null == affectedTargetIds ? _self.affectedTargetIds : affectedTargetIds // ignore: cast_nullable_to_non_nullable
as List<String>,
  ));
}

}


/// Adds pattern-matching-related methods to [ScheduleVersion].
extension ScheduleVersionPatterns on ScheduleVersion {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _ScheduleVersion value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _ScheduleVersion() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _ScheduleVersion value)  $default,){
final _that = this;
switch (_that) {
case _ScheduleVersion():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _ScheduleVersion value)?  $default,){
final _that = this;
switch (_that) {
case _ScheduleVersion() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( int number,  DateTime createdAt,  String reason,  List<ScheduledTarget> targets,  List<String> affectedTargetIds)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _ScheduleVersion() when $default != null:
return $default(_that.number,_that.createdAt,_that.reason,_that.targets,_that.affectedTargetIds);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( int number,  DateTime createdAt,  String reason,  List<ScheduledTarget> targets,  List<String> affectedTargetIds)  $default,) {final _that = this;
switch (_that) {
case _ScheduleVersion():
return $default(_that.number,_that.createdAt,_that.reason,_that.targets,_that.affectedTargetIds);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( int number,  DateTime createdAt,  String reason,  List<ScheduledTarget> targets,  List<String> affectedTargetIds)?  $default,) {final _that = this;
switch (_that) {
case _ScheduleVersion() when $default != null:
return $default(_that.number,_that.createdAt,_that.reason,_that.targets,_that.affectedTargetIds);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _ScheduleVersion implements ScheduleVersion {
  const _ScheduleVersion({required this.number, required this.createdAt, required this.reason, required final  List<ScheduledTarget> targets, final  List<String> affectedTargetIds = const []}): _targets = targets,_affectedTargetIds = affectedTargetIds;
  factory _ScheduleVersion.fromJson(Map<String, dynamic> json) => _$ScheduleVersionFromJson(json);

@override final  int number;
@override final  DateTime createdAt;
@override final  String reason;
 final  List<ScheduledTarget> _targets;
@override List<ScheduledTarget> get targets {
  if (_targets is EqualUnmodifiableListView) return _targets;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_targets);
}

 final  List<String> _affectedTargetIds;
@override@JsonKey() List<String> get affectedTargetIds {
  if (_affectedTargetIds is EqualUnmodifiableListView) return _affectedTargetIds;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_affectedTargetIds);
}


/// Create a copy of ScheduleVersion
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$ScheduleVersionCopyWith<_ScheduleVersion> get copyWith => __$ScheduleVersionCopyWithImpl<_ScheduleVersion>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$ScheduleVersionToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _ScheduleVersion&&(identical(other.number, number) || other.number == number)&&(identical(other.createdAt, createdAt) || other.createdAt == createdAt)&&(identical(other.reason, reason) || other.reason == reason)&&const DeepCollectionEquality().equals(other._targets, _targets)&&const DeepCollectionEquality().equals(other._affectedTargetIds, _affectedTargetIds));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,number,createdAt,reason,const DeepCollectionEquality().hash(_targets),const DeepCollectionEquality().hash(_affectedTargetIds));

@override
String toString() {
  return 'ScheduleVersion(number: $number, createdAt: $createdAt, reason: $reason, targets: $targets, affectedTargetIds: $affectedTargetIds)';
}


}

/// @nodoc
abstract mixin class _$ScheduleVersionCopyWith<$Res> implements $ScheduleVersionCopyWith<$Res> {
  factory _$ScheduleVersionCopyWith(_ScheduleVersion value, $Res Function(_ScheduleVersion) _then) = __$ScheduleVersionCopyWithImpl;
@override @useResult
$Res call({
 int number, DateTime createdAt, String reason, List<ScheduledTarget> targets, List<String> affectedTargetIds
});




}
/// @nodoc
class __$ScheduleVersionCopyWithImpl<$Res>
    implements _$ScheduleVersionCopyWith<$Res> {
  __$ScheduleVersionCopyWithImpl(this._self, this._then);

  final _ScheduleVersion _self;
  final $Res Function(_ScheduleVersion) _then;

/// Create a copy of ScheduleVersion
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? number = null,Object? createdAt = null,Object? reason = null,Object? targets = null,Object? affectedTargetIds = null,}) {
  return _then(_ScheduleVersion(
number: null == number ? _self.number : number // ignore: cast_nullable_to_non_nullable
as int,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime,reason: null == reason ? _self.reason : reason // ignore: cast_nullable_to_non_nullable
as String,targets: null == targets ? _self._targets : targets // ignore: cast_nullable_to_non_nullable
as List<ScheduledTarget>,affectedTargetIds: null == affectedTargetIds ? _self._affectedTargetIds : affectedTargetIds // ignore: cast_nullable_to_non_nullable
as List<String>,
  ));
}


}


/// @nodoc
mixin _$ObservationPlan {

 List<ScheduleVersion> get versions; DataSource get source;
/// Create a copy of ObservationPlan
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ObservationPlanCopyWith<ObservationPlan> get copyWith => _$ObservationPlanCopyWithImpl<ObservationPlan>(this as ObservationPlan, _$identity);

  /// Serializes this ObservationPlan to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ObservationPlan&&const DeepCollectionEquality().equals(other.versions, versions)&&(identical(other.source, source) || other.source == source));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,const DeepCollectionEquality().hash(versions),source);

@override
String toString() {
  return 'ObservationPlan(versions: $versions, source: $source)';
}


}

/// @nodoc
abstract mixin class $ObservationPlanCopyWith<$Res>  {
  factory $ObservationPlanCopyWith(ObservationPlan value, $Res Function(ObservationPlan) _then) = _$ObservationPlanCopyWithImpl;
@useResult
$Res call({
 List<ScheduleVersion> versions, DataSource source
});




}
/// @nodoc
class _$ObservationPlanCopyWithImpl<$Res>
    implements $ObservationPlanCopyWith<$Res> {
  _$ObservationPlanCopyWithImpl(this._self, this._then);

  final ObservationPlan _self;
  final $Res Function(ObservationPlan) _then;

/// Create a copy of ObservationPlan
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? versions = null,Object? source = null,}) {
  return _then(_self.copyWith(
versions: null == versions ? _self.versions : versions // ignore: cast_nullable_to_non_nullable
as List<ScheduleVersion>,source: null == source ? _self.source : source // ignore: cast_nullable_to_non_nullable
as DataSource,
  ));
}

}


/// Adds pattern-matching-related methods to [ObservationPlan].
extension ObservationPlanPatterns on ObservationPlan {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _ObservationPlan value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _ObservationPlan() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _ObservationPlan value)  $default,){
final _that = this;
switch (_that) {
case _ObservationPlan():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _ObservationPlan value)?  $default,){
final _that = this;
switch (_that) {
case _ObservationPlan() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( List<ScheduleVersion> versions,  DataSource source)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _ObservationPlan() when $default != null:
return $default(_that.versions,_that.source);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( List<ScheduleVersion> versions,  DataSource source)  $default,) {final _that = this;
switch (_that) {
case _ObservationPlan():
return $default(_that.versions,_that.source);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( List<ScheduleVersion> versions,  DataSource source)?  $default,) {final _that = this;
switch (_that) {
case _ObservationPlan() when $default != null:
return $default(_that.versions,_that.source);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _ObservationPlan extends ObservationPlan {
  const _ObservationPlan({required final  List<ScheduleVersion> versions, this.source = DataSource.demo}): _versions = versions,super._();
  factory _ObservationPlan.fromJson(Map<String, dynamic> json) => _$ObservationPlanFromJson(json);

 final  List<ScheduleVersion> _versions;
@override List<ScheduleVersion> get versions {
  if (_versions is EqualUnmodifiableListView) return _versions;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_versions);
}

@override@JsonKey() final  DataSource source;

/// Create a copy of ObservationPlan
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$ObservationPlanCopyWith<_ObservationPlan> get copyWith => __$ObservationPlanCopyWithImpl<_ObservationPlan>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$ObservationPlanToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _ObservationPlan&&const DeepCollectionEquality().equals(other._versions, _versions)&&(identical(other.source, source) || other.source == source));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,const DeepCollectionEquality().hash(_versions),source);

@override
String toString() {
  return 'ObservationPlan(versions: $versions, source: $source)';
}


}

/// @nodoc
abstract mixin class _$ObservationPlanCopyWith<$Res> implements $ObservationPlanCopyWith<$Res> {
  factory _$ObservationPlanCopyWith(_ObservationPlan value, $Res Function(_ObservationPlan) _then) = __$ObservationPlanCopyWithImpl;
@override @useResult
$Res call({
 List<ScheduleVersion> versions, DataSource source
});




}
/// @nodoc
class __$ObservationPlanCopyWithImpl<$Res>
    implements _$ObservationPlanCopyWith<$Res> {
  __$ObservationPlanCopyWithImpl(this._self, this._then);

  final _ObservationPlan _self;
  final $Res Function(_ObservationPlan) _then;

/// Create a copy of ObservationPlan
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? versions = null,Object? source = null,}) {
  return _then(_ObservationPlan(
versions: null == versions ? _self._versions : versions // ignore: cast_nullable_to_non_nullable
as List<ScheduleVersion>,source: null == source ? _self.source : source // ignore: cast_nullable_to_non_nullable
as DataSource,
  ));
}


}


/// @nodoc
mixin _$Trip {

 Coordinates get origin; Coordinates get destination; double? get distanceKm; int? get durationMinutes; String? get route; DateTime? get arrival;
/// Create a copy of Trip
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$TripCopyWith<Trip> get copyWith => _$TripCopyWithImpl<Trip>(this as Trip, _$identity);

  /// Serializes this Trip to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is Trip&&(identical(other.origin, origin) || other.origin == origin)&&(identical(other.destination, destination) || other.destination == destination)&&(identical(other.distanceKm, distanceKm) || other.distanceKm == distanceKm)&&(identical(other.durationMinutes, durationMinutes) || other.durationMinutes == durationMinutes)&&(identical(other.route, route) || other.route == route)&&(identical(other.arrival, arrival) || other.arrival == arrival));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,origin,destination,distanceKm,durationMinutes,route,arrival);

@override
String toString() {
  return 'Trip(origin: $origin, destination: $destination, distanceKm: $distanceKm, durationMinutes: $durationMinutes, route: $route, arrival: $arrival)';
}


}

/// @nodoc
abstract mixin class $TripCopyWith<$Res>  {
  factory $TripCopyWith(Trip value, $Res Function(Trip) _then) = _$TripCopyWithImpl;
@useResult
$Res call({
 Coordinates origin, Coordinates destination, double? distanceKm, int? durationMinutes, String? route, DateTime? arrival
});


$CoordinatesCopyWith<$Res> get origin;$CoordinatesCopyWith<$Res> get destination;

}
/// @nodoc
class _$TripCopyWithImpl<$Res>
    implements $TripCopyWith<$Res> {
  _$TripCopyWithImpl(this._self, this._then);

  final Trip _self;
  final $Res Function(Trip) _then;

/// Create a copy of Trip
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? origin = null,Object? destination = null,Object? distanceKm = freezed,Object? durationMinutes = freezed,Object? route = freezed,Object? arrival = freezed,}) {
  return _then(_self.copyWith(
origin: null == origin ? _self.origin : origin // ignore: cast_nullable_to_non_nullable
as Coordinates,destination: null == destination ? _self.destination : destination // ignore: cast_nullable_to_non_nullable
as Coordinates,distanceKm: freezed == distanceKm ? _self.distanceKm : distanceKm // ignore: cast_nullable_to_non_nullable
as double?,durationMinutes: freezed == durationMinutes ? _self.durationMinutes : durationMinutes // ignore: cast_nullable_to_non_nullable
as int?,route: freezed == route ? _self.route : route // ignore: cast_nullable_to_non_nullable
as String?,arrival: freezed == arrival ? _self.arrival : arrival // ignore: cast_nullable_to_non_nullable
as DateTime?,
  ));
}
/// Create a copy of Trip
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$CoordinatesCopyWith<$Res> get origin {

  return $CoordinatesCopyWith<$Res>(_self.origin, (value) {
    return _then(_self.copyWith(origin: value));
  });
}/// Create a copy of Trip
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$CoordinatesCopyWith<$Res> get destination {

  return $CoordinatesCopyWith<$Res>(_self.destination, (value) {
    return _then(_self.copyWith(destination: value));
  });
}
}


/// Adds pattern-matching-related methods to [Trip].
extension TripPatterns on Trip {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _Trip value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _Trip() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _Trip value)  $default,){
final _that = this;
switch (_that) {
case _Trip():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _Trip value)?  $default,){
final _that = this;
switch (_that) {
case _Trip() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( Coordinates origin,  Coordinates destination,  double? distanceKm,  int? durationMinutes,  String? route,  DateTime? arrival)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _Trip() when $default != null:
return $default(_that.origin,_that.destination,_that.distanceKm,_that.durationMinutes,_that.route,_that.arrival);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( Coordinates origin,  Coordinates destination,  double? distanceKm,  int? durationMinutes,  String? route,  DateTime? arrival)  $default,) {final _that = this;
switch (_that) {
case _Trip():
return $default(_that.origin,_that.destination,_that.distanceKm,_that.durationMinutes,_that.route,_that.arrival);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( Coordinates origin,  Coordinates destination,  double? distanceKm,  int? durationMinutes,  String? route,  DateTime? arrival)?  $default,) {final _that = this;
switch (_that) {
case _Trip() when $default != null:
return $default(_that.origin,_that.destination,_that.distanceKm,_that.durationMinutes,_that.route,_that.arrival);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _Trip implements Trip {
  const _Trip({required this.origin, required this.destination, this.distanceKm, this.durationMinutes, this.route, this.arrival});
  factory _Trip.fromJson(Map<String, dynamic> json) => _$TripFromJson(json);

@override final  Coordinates origin;
@override final  Coordinates destination;
@override final  double? distanceKm;
@override final  int? durationMinutes;
@override final  String? route;
@override final  DateTime? arrival;

/// Create a copy of Trip
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$TripCopyWith<_Trip> get copyWith => __$TripCopyWithImpl<_Trip>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$TripToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _Trip&&(identical(other.origin, origin) || other.origin == origin)&&(identical(other.destination, destination) || other.destination == destination)&&(identical(other.distanceKm, distanceKm) || other.distanceKm == distanceKm)&&(identical(other.durationMinutes, durationMinutes) || other.durationMinutes == durationMinutes)&&(identical(other.route, route) || other.route == route)&&(identical(other.arrival, arrival) || other.arrival == arrival));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,origin,destination,distanceKm,durationMinutes,route,arrival);

@override
String toString() {
  return 'Trip(origin: $origin, destination: $destination, distanceKm: $distanceKm, durationMinutes: $durationMinutes, route: $route, arrival: $arrival)';
}


}

/// @nodoc
abstract mixin class _$TripCopyWith<$Res> implements $TripCopyWith<$Res> {
  factory _$TripCopyWith(_Trip value, $Res Function(_Trip) _then) = __$TripCopyWithImpl;
@override @useResult
$Res call({
 Coordinates origin, Coordinates destination, double? distanceKm, int? durationMinutes, String? route, DateTime? arrival
});


@override $CoordinatesCopyWith<$Res> get origin;@override $CoordinatesCopyWith<$Res> get destination;

}
/// @nodoc
class __$TripCopyWithImpl<$Res>
    implements _$TripCopyWith<$Res> {
  __$TripCopyWithImpl(this._self, this._then);

  final _Trip _self;
  final $Res Function(_Trip) _then;

/// Create a copy of Trip
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? origin = null,Object? destination = null,Object? distanceKm = freezed,Object? durationMinutes = freezed,Object? route = freezed,Object? arrival = freezed,}) {
  return _then(_Trip(
origin: null == origin ? _self.origin : origin // ignore: cast_nullable_to_non_nullable
as Coordinates,destination: null == destination ? _self.destination : destination // ignore: cast_nullable_to_non_nullable
as Coordinates,distanceKm: freezed == distanceKm ? _self.distanceKm : distanceKm // ignore: cast_nullable_to_non_nullable
as double?,durationMinutes: freezed == durationMinutes ? _self.durationMinutes : durationMinutes // ignore: cast_nullable_to_non_nullable
as int?,route: freezed == route ? _self.route : route // ignore: cast_nullable_to_non_nullable
as String?,arrival: freezed == arrival ? _self.arrival : arrival // ignore: cast_nullable_to_non_nullable
as DateTime?,
  ));
}

/// Create a copy of Trip
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$CoordinatesCopyWith<$Res> get origin {

  return $CoordinatesCopyWith<$Res>(_self.origin, (value) {
    return _then(_self.copyWith(origin: value));
  });
}/// Create a copy of Trip
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$CoordinatesCopyWith<$Res> get destination {

  return $CoordinatesCopyWith<$Res>(_self.destination, (value) {
    return _then(_self.copyWith(destination: value));
  });
}
}


/// @nodoc
mixin _$EquipmentChecklist {

 List<String> get preparedIds; List<String> get missingIds; bool get confirmed;
/// Create a copy of EquipmentChecklist
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$EquipmentChecklistCopyWith<EquipmentChecklist> get copyWith => _$EquipmentChecklistCopyWithImpl<EquipmentChecklist>(this as EquipmentChecklist, _$identity);

  /// Serializes this EquipmentChecklist to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is EquipmentChecklist&&const DeepCollectionEquality().equals(other.preparedIds, preparedIds)&&const DeepCollectionEquality().equals(other.missingIds, missingIds)&&(identical(other.confirmed, confirmed) || other.confirmed == confirmed));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,const DeepCollectionEquality().hash(preparedIds),const DeepCollectionEquality().hash(missingIds),confirmed);

@override
String toString() {
  return 'EquipmentChecklist(preparedIds: $preparedIds, missingIds: $missingIds, confirmed: $confirmed)';
}


}

/// @nodoc
abstract mixin class $EquipmentChecklistCopyWith<$Res>  {
  factory $EquipmentChecklistCopyWith(EquipmentChecklist value, $Res Function(EquipmentChecklist) _then) = _$EquipmentChecklistCopyWithImpl;
@useResult
$Res call({
 List<String> preparedIds, List<String> missingIds, bool confirmed
});




}
/// @nodoc
class _$EquipmentChecklistCopyWithImpl<$Res>
    implements $EquipmentChecklistCopyWith<$Res> {
  _$EquipmentChecklistCopyWithImpl(this._self, this._then);

  final EquipmentChecklist _self;
  final $Res Function(EquipmentChecklist) _then;

/// Create a copy of EquipmentChecklist
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? preparedIds = null,Object? missingIds = null,Object? confirmed = null,}) {
  return _then(_self.copyWith(
preparedIds: null == preparedIds ? _self.preparedIds : preparedIds // ignore: cast_nullable_to_non_nullable
as List<String>,missingIds: null == missingIds ? _self.missingIds : missingIds // ignore: cast_nullable_to_non_nullable
as List<String>,confirmed: null == confirmed ? _self.confirmed : confirmed // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}

}


/// Adds pattern-matching-related methods to [EquipmentChecklist].
extension EquipmentChecklistPatterns on EquipmentChecklist {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _EquipmentChecklist value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _EquipmentChecklist() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _EquipmentChecklist value)  $default,){
final _that = this;
switch (_that) {
case _EquipmentChecklist():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _EquipmentChecklist value)?  $default,){
final _that = this;
switch (_that) {
case _EquipmentChecklist() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( List<String> preparedIds,  List<String> missingIds,  bool confirmed)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _EquipmentChecklist() when $default != null:
return $default(_that.preparedIds,_that.missingIds,_that.confirmed);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( List<String> preparedIds,  List<String> missingIds,  bool confirmed)  $default,) {final _that = this;
switch (_that) {
case _EquipmentChecklist():
return $default(_that.preparedIds,_that.missingIds,_that.confirmed);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( List<String> preparedIds,  List<String> missingIds,  bool confirmed)?  $default,) {final _that = this;
switch (_that) {
case _EquipmentChecklist() when $default != null:
return $default(_that.preparedIds,_that.missingIds,_that.confirmed);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _EquipmentChecklist implements EquipmentChecklist {
  const _EquipmentChecklist({final  List<String> preparedIds = const [], final  List<String> missingIds = const [], this.confirmed = false}): _preparedIds = preparedIds,_missingIds = missingIds;
  factory _EquipmentChecklist.fromJson(Map<String, dynamic> json) => _$EquipmentChecklistFromJson(json);

 final  List<String> _preparedIds;
@override@JsonKey() List<String> get preparedIds {
  if (_preparedIds is EqualUnmodifiableListView) return _preparedIds;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_preparedIds);
}

 final  List<String> _missingIds;
@override@JsonKey() List<String> get missingIds {
  if (_missingIds is EqualUnmodifiableListView) return _missingIds;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_missingIds);
}

@override@JsonKey() final  bool confirmed;

/// Create a copy of EquipmentChecklist
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$EquipmentChecklistCopyWith<_EquipmentChecklist> get copyWith => __$EquipmentChecklistCopyWithImpl<_EquipmentChecklist>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$EquipmentChecklistToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _EquipmentChecklist&&const DeepCollectionEquality().equals(other._preparedIds, _preparedIds)&&const DeepCollectionEquality().equals(other._missingIds, _missingIds)&&(identical(other.confirmed, confirmed) || other.confirmed == confirmed));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,const DeepCollectionEquality().hash(_preparedIds),const DeepCollectionEquality().hash(_missingIds),confirmed);

@override
String toString() {
  return 'EquipmentChecklist(preparedIds: $preparedIds, missingIds: $missingIds, confirmed: $confirmed)';
}


}

/// @nodoc
abstract mixin class _$EquipmentChecklistCopyWith<$Res> implements $EquipmentChecklistCopyWith<$Res> {
  factory _$EquipmentChecklistCopyWith(_EquipmentChecklist value, $Res Function(_EquipmentChecklist) _then) = __$EquipmentChecklistCopyWithImpl;
@override @useResult
$Res call({
 List<String> preparedIds, List<String> missingIds, bool confirmed
});




}
/// @nodoc
class __$EquipmentChecklistCopyWithImpl<$Res>
    implements _$EquipmentChecklistCopyWith<$Res> {
  __$EquipmentChecklistCopyWithImpl(this._self, this._then);

  final _EquipmentChecklist _self;
  final $Res Function(_EquipmentChecklist) _then;

/// Create a copy of EquipmentChecklist
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? preparedIds = null,Object? missingIds = null,Object? confirmed = null,}) {
  return _then(_EquipmentChecklist(
preparedIds: null == preparedIds ? _self._preparedIds : preparedIds // ignore: cast_nullable_to_non_nullable
as List<String>,missingIds: null == missingIds ? _self._missingIds : missingIds // ignore: cast_nullable_to_non_nullable
as List<String>,confirmed: null == confirmed ? _self.confirmed : confirmed // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}


}


/// @nodoc
mixin _$SessionResult {

 String get targetId; TargetOutcome get outcome; DateTime get recordedAt;
/// Create a copy of SessionResult
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SessionResultCopyWith<SessionResult> get copyWith => _$SessionResultCopyWithImpl<SessionResult>(this as SessionResult, _$identity);

  /// Serializes this SessionResult to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is SessionResult&&(identical(other.targetId, targetId) || other.targetId == targetId)&&(identical(other.outcome, outcome) || other.outcome == outcome)&&(identical(other.recordedAt, recordedAt) || other.recordedAt == recordedAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,targetId,outcome,recordedAt);

@override
String toString() {
  return 'SessionResult(targetId: $targetId, outcome: $outcome, recordedAt: $recordedAt)';
}


}

/// @nodoc
abstract mixin class $SessionResultCopyWith<$Res>  {
  factory $SessionResultCopyWith(SessionResult value, $Res Function(SessionResult) _then) = _$SessionResultCopyWithImpl;
@useResult
$Res call({
 String targetId, TargetOutcome outcome, DateTime recordedAt
});




}
/// @nodoc
class _$SessionResultCopyWithImpl<$Res>
    implements $SessionResultCopyWith<$Res> {
  _$SessionResultCopyWithImpl(this._self, this._then);

  final SessionResult _self;
  final $Res Function(SessionResult) _then;

/// Create a copy of SessionResult
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? targetId = null,Object? outcome = null,Object? recordedAt = null,}) {
  return _then(_self.copyWith(
targetId: null == targetId ? _self.targetId : targetId // ignore: cast_nullable_to_non_nullable
as String,outcome: null == outcome ? _self.outcome : outcome // ignore: cast_nullable_to_non_nullable
as TargetOutcome,recordedAt: null == recordedAt ? _self.recordedAt : recordedAt // ignore: cast_nullable_to_non_nullable
as DateTime,
  ));
}

}


/// Adds pattern-matching-related methods to [SessionResult].
extension SessionResultPatterns on SessionResult {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _SessionResult value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _SessionResult() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _SessionResult value)  $default,){
final _that = this;
switch (_that) {
case _SessionResult():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _SessionResult value)?  $default,){
final _that = this;
switch (_that) {
case _SessionResult() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String targetId,  TargetOutcome outcome,  DateTime recordedAt)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _SessionResult() when $default != null:
return $default(_that.targetId,_that.outcome,_that.recordedAt);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String targetId,  TargetOutcome outcome,  DateTime recordedAt)  $default,) {final _that = this;
switch (_that) {
case _SessionResult():
return $default(_that.targetId,_that.outcome,_that.recordedAt);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String targetId,  TargetOutcome outcome,  DateTime recordedAt)?  $default,) {final _that = this;
switch (_that) {
case _SessionResult() when $default != null:
return $default(_that.targetId,_that.outcome,_that.recordedAt);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _SessionResult implements SessionResult {
  const _SessionResult({required this.targetId, required this.outcome, required this.recordedAt});
  factory _SessionResult.fromJson(Map<String, dynamic> json) => _$SessionResultFromJson(json);

@override final  String targetId;
@override final  TargetOutcome outcome;
@override final  DateTime recordedAt;

/// Create a copy of SessionResult
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$SessionResultCopyWith<_SessionResult> get copyWith => __$SessionResultCopyWithImpl<_SessionResult>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$SessionResultToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _SessionResult&&(identical(other.targetId, targetId) || other.targetId == targetId)&&(identical(other.outcome, outcome) || other.outcome == outcome)&&(identical(other.recordedAt, recordedAt) || other.recordedAt == recordedAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,targetId,outcome,recordedAt);

@override
String toString() {
  return 'SessionResult(targetId: $targetId, outcome: $outcome, recordedAt: $recordedAt)';
}


}

/// @nodoc
abstract mixin class _$SessionResultCopyWith<$Res> implements $SessionResultCopyWith<$Res> {
  factory _$SessionResultCopyWith(_SessionResult value, $Res Function(_SessionResult) _then) = __$SessionResultCopyWithImpl;
@override @useResult
$Res call({
 String targetId, TargetOutcome outcome, DateTime recordedAt
});




}
/// @nodoc
class __$SessionResultCopyWithImpl<$Res>
    implements _$SessionResultCopyWith<$Res> {
  __$SessionResultCopyWithImpl(this._self, this._then);

  final _SessionResult _self;
  final $Res Function(_SessionResult) _then;

/// Create a copy of SessionResult
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? targetId = null,Object? outcome = null,Object? recordedAt = null,}) {
  return _then(_SessionResult(
targetId: null == targetId ? _self.targetId : targetId // ignore: cast_nullable_to_non_nullable
as String,outcome: null == outcome ? _self.outcome : outcome // ignore: cast_nullable_to_non_nullable
as TargetOutcome,recordedAt: null == recordedAt ? _self.recordedAt : recordedAt // ignore: cast_nullable_to_non_nullable
as DateTime,
  ));
}


}


/// @nodoc
mixin _$ObservationSession {

 DateTime get startedAt; DateTime get endedAt; int get elapsedSeconds; List<SessionResult> get results; String get notes; List<String> get photoPaths;
/// Create a copy of ObservationSession
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ObservationSessionCopyWith<ObservationSession> get copyWith => _$ObservationSessionCopyWithImpl<ObservationSession>(this as ObservationSession, _$identity);

  /// Serializes this ObservationSession to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ObservationSession&&(identical(other.startedAt, startedAt) || other.startedAt == startedAt)&&(identical(other.endedAt, endedAt) || other.endedAt == endedAt)&&(identical(other.elapsedSeconds, elapsedSeconds) || other.elapsedSeconds == elapsedSeconds)&&const DeepCollectionEquality().equals(other.results, results)&&(identical(other.notes, notes) || other.notes == notes)&&const DeepCollectionEquality().equals(other.photoPaths, photoPaths));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,startedAt,endedAt,elapsedSeconds,const DeepCollectionEquality().hash(results),notes,const DeepCollectionEquality().hash(photoPaths));

@override
String toString() {
  return 'ObservationSession(startedAt: $startedAt, endedAt: $endedAt, elapsedSeconds: $elapsedSeconds, results: $results, notes: $notes, photoPaths: $photoPaths)';
}


}

/// @nodoc
abstract mixin class $ObservationSessionCopyWith<$Res>  {
  factory $ObservationSessionCopyWith(ObservationSession value, $Res Function(ObservationSession) _then) = _$ObservationSessionCopyWithImpl;
@useResult
$Res call({
 DateTime startedAt, DateTime endedAt, int elapsedSeconds, List<SessionResult> results, String notes, List<String> photoPaths
});




}
/// @nodoc
class _$ObservationSessionCopyWithImpl<$Res>
    implements $ObservationSessionCopyWith<$Res> {
  _$ObservationSessionCopyWithImpl(this._self, this._then);

  final ObservationSession _self;
  final $Res Function(ObservationSession) _then;

/// Create a copy of ObservationSession
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? startedAt = null,Object? endedAt = null,Object? elapsedSeconds = null,Object? results = null,Object? notes = null,Object? photoPaths = null,}) {
  return _then(_self.copyWith(
startedAt: null == startedAt ? _self.startedAt : startedAt // ignore: cast_nullable_to_non_nullable
as DateTime,endedAt: null == endedAt ? _self.endedAt : endedAt // ignore: cast_nullable_to_non_nullable
as DateTime,elapsedSeconds: null == elapsedSeconds ? _self.elapsedSeconds : elapsedSeconds // ignore: cast_nullable_to_non_nullable
as int,results: null == results ? _self.results : results // ignore: cast_nullable_to_non_nullable
as List<SessionResult>,notes: null == notes ? _self.notes : notes // ignore: cast_nullable_to_non_nullable
as String,photoPaths: null == photoPaths ? _self.photoPaths : photoPaths // ignore: cast_nullable_to_non_nullable
as List<String>,
  ));
}

}


/// Adds pattern-matching-related methods to [ObservationSession].
extension ObservationSessionPatterns on ObservationSession {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _ObservationSession value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _ObservationSession() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _ObservationSession value)  $default,){
final _that = this;
switch (_that) {
case _ObservationSession():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _ObservationSession value)?  $default,){
final _that = this;
switch (_that) {
case _ObservationSession() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( DateTime startedAt,  DateTime endedAt,  int elapsedSeconds,  List<SessionResult> results,  String notes,  List<String> photoPaths)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _ObservationSession() when $default != null:
return $default(_that.startedAt,_that.endedAt,_that.elapsedSeconds,_that.results,_that.notes,_that.photoPaths);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( DateTime startedAt,  DateTime endedAt,  int elapsedSeconds,  List<SessionResult> results,  String notes,  List<String> photoPaths)  $default,) {final _that = this;
switch (_that) {
case _ObservationSession():
return $default(_that.startedAt,_that.endedAt,_that.elapsedSeconds,_that.results,_that.notes,_that.photoPaths);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( DateTime startedAt,  DateTime endedAt,  int elapsedSeconds,  List<SessionResult> results,  String notes,  List<String> photoPaths)?  $default,) {final _that = this;
switch (_that) {
case _ObservationSession() when $default != null:
return $default(_that.startedAt,_that.endedAt,_that.elapsedSeconds,_that.results,_that.notes,_that.photoPaths);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _ObservationSession implements ObservationSession {
  const _ObservationSession({required this.startedAt, required this.endedAt, required this.elapsedSeconds, required final  List<SessionResult> results, this.notes = '', final  List<String> photoPaths = const []}): _results = results,_photoPaths = photoPaths;
  factory _ObservationSession.fromJson(Map<String, dynamic> json) => _$ObservationSessionFromJson(json);

@override final  DateTime startedAt;
@override final  DateTime endedAt;
@override final  int elapsedSeconds;
 final  List<SessionResult> _results;
@override List<SessionResult> get results {
  if (_results is EqualUnmodifiableListView) return _results;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_results);
}

@override@JsonKey() final  String notes;
 final  List<String> _photoPaths;
@override@JsonKey() List<String> get photoPaths {
  if (_photoPaths is EqualUnmodifiableListView) return _photoPaths;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_photoPaths);
}


/// Create a copy of ObservationSession
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$ObservationSessionCopyWith<_ObservationSession> get copyWith => __$ObservationSessionCopyWithImpl<_ObservationSession>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$ObservationSessionToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _ObservationSession&&(identical(other.startedAt, startedAt) || other.startedAt == startedAt)&&(identical(other.endedAt, endedAt) || other.endedAt == endedAt)&&(identical(other.elapsedSeconds, elapsedSeconds) || other.elapsedSeconds == elapsedSeconds)&&const DeepCollectionEquality().equals(other._results, _results)&&(identical(other.notes, notes) || other.notes == notes)&&const DeepCollectionEquality().equals(other._photoPaths, _photoPaths));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,startedAt,endedAt,elapsedSeconds,const DeepCollectionEquality().hash(_results),notes,const DeepCollectionEquality().hash(_photoPaths));

@override
String toString() {
  return 'ObservationSession(startedAt: $startedAt, endedAt: $endedAt, elapsedSeconds: $elapsedSeconds, results: $results, notes: $notes, photoPaths: $photoPaths)';
}


}

/// @nodoc
abstract mixin class _$ObservationSessionCopyWith<$Res> implements $ObservationSessionCopyWith<$Res> {
  factory _$ObservationSessionCopyWith(_ObservationSession value, $Res Function(_ObservationSession) _then) = __$ObservationSessionCopyWithImpl;
@override @useResult
$Res call({
 DateTime startedAt, DateTime endedAt, int elapsedSeconds, List<SessionResult> results, String notes, List<String> photoPaths
});




}
/// @nodoc
class __$ObservationSessionCopyWithImpl<$Res>
    implements _$ObservationSessionCopyWith<$Res> {
  __$ObservationSessionCopyWithImpl(this._self, this._then);

  final _ObservationSession _self;
  final $Res Function(_ObservationSession) _then;

/// Create a copy of ObservationSession
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? startedAt = null,Object? endedAt = null,Object? elapsedSeconds = null,Object? results = null,Object? notes = null,Object? photoPaths = null,}) {
  return _then(_ObservationSession(
startedAt: null == startedAt ? _self.startedAt : startedAt // ignore: cast_nullable_to_non_nullable
as DateTime,endedAt: null == endedAt ? _self.endedAt : endedAt // ignore: cast_nullable_to_non_nullable
as DateTime,elapsedSeconds: null == elapsedSeconds ? _self.elapsedSeconds : elapsedSeconds // ignore: cast_nullable_to_non_nullable
as int,results: null == results ? _self._results : results // ignore: cast_nullable_to_non_nullable
as List<SessionResult>,notes: null == notes ? _self.notes : notes // ignore: cast_nullable_to_non_nullable
as String,photoPaths: null == photoPaths ? _self._photoPaths : photoPaths // ignore: cast_nullable_to_non_nullable
as List<String>,
  ));
}


}


/// @nodoc
mixin _$ObservationMission {

 String get id; ObservationRequirements get requirements; MissionStatus get status; List<TargetRequest> get targets; EquipmentProfile? get equipment; CandidateLocation? get selectedLocation; ObservationPlan? get plan; Trip? get trip; EquipmentChecklist get checklist; DateTime? get startedAt; DateTime? get runningSince; int get elapsedSeconds; List<SessionResult> get results; String get notes; ObservationSession? get session;
/// Create a copy of ObservationMission
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ObservationMissionCopyWith<ObservationMission> get copyWith => _$ObservationMissionCopyWithImpl<ObservationMission>(this as ObservationMission, _$identity);

  /// Serializes this ObservationMission to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ObservationMission&&(identical(other.id, id) || other.id == id)&&(identical(other.requirements, requirements) || other.requirements == requirements)&&(identical(other.status, status) || other.status == status)&&const DeepCollectionEquality().equals(other.targets, targets)&&(identical(other.equipment, equipment) || other.equipment == equipment)&&(identical(other.selectedLocation, selectedLocation) || other.selectedLocation == selectedLocation)&&(identical(other.plan, plan) || other.plan == plan)&&(identical(other.trip, trip) || other.trip == trip)&&(identical(other.checklist, checklist) || other.checklist == checklist)&&(identical(other.startedAt, startedAt) || other.startedAt == startedAt)&&(identical(other.runningSince, runningSince) || other.runningSince == runningSince)&&(identical(other.elapsedSeconds, elapsedSeconds) || other.elapsedSeconds == elapsedSeconds)&&const DeepCollectionEquality().equals(other.results, results)&&(identical(other.notes, notes) || other.notes == notes)&&(identical(other.session, session) || other.session == session));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,requirements,status,const DeepCollectionEquality().hash(targets),equipment,selectedLocation,plan,trip,checklist,startedAt,runningSince,elapsedSeconds,const DeepCollectionEquality().hash(results),notes,session);

@override
String toString() {
  return 'ObservationMission(id: $id, requirements: $requirements, status: $status, targets: $targets, equipment: $equipment, selectedLocation: $selectedLocation, plan: $plan, trip: $trip, checklist: $checklist, startedAt: $startedAt, runningSince: $runningSince, elapsedSeconds: $elapsedSeconds, results: $results, notes: $notes, session: $session)';
}


}

/// @nodoc
abstract mixin class $ObservationMissionCopyWith<$Res>  {
  factory $ObservationMissionCopyWith(ObservationMission value, $Res Function(ObservationMission) _then) = _$ObservationMissionCopyWithImpl;
@useResult
$Res call({
 String id, ObservationRequirements requirements, MissionStatus status, List<TargetRequest> targets, EquipmentProfile? equipment, CandidateLocation? selectedLocation, ObservationPlan? plan, Trip? trip, EquipmentChecklist checklist, DateTime? startedAt, DateTime? runningSince, int elapsedSeconds, List<SessionResult> results, String notes, ObservationSession? session
});


$ObservationRequirementsCopyWith<$Res> get requirements;$EquipmentProfileCopyWith<$Res>? get equipment;$CandidateLocationCopyWith<$Res>? get selectedLocation;$ObservationPlanCopyWith<$Res>? get plan;$TripCopyWith<$Res>? get trip;$EquipmentChecklistCopyWith<$Res> get checklist;$ObservationSessionCopyWith<$Res>? get session;

}
/// @nodoc
class _$ObservationMissionCopyWithImpl<$Res>
    implements $ObservationMissionCopyWith<$Res> {
  _$ObservationMissionCopyWithImpl(this._self, this._then);

  final ObservationMission _self;
  final $Res Function(ObservationMission) _then;

/// Create a copy of ObservationMission
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? requirements = null,Object? status = null,Object? targets = null,Object? equipment = freezed,Object? selectedLocation = freezed,Object? plan = freezed,Object? trip = freezed,Object? checklist = null,Object? startedAt = freezed,Object? runningSince = freezed,Object? elapsedSeconds = null,Object? results = null,Object? notes = null,Object? session = freezed,}) {
  return _then(_self.copyWith(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,requirements: null == requirements ? _self.requirements : requirements // ignore: cast_nullable_to_non_nullable
as ObservationRequirements,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as MissionStatus,targets: null == targets ? _self.targets : targets // ignore: cast_nullable_to_non_nullable
as List<TargetRequest>,equipment: freezed == equipment ? _self.equipment : equipment // ignore: cast_nullable_to_non_nullable
as EquipmentProfile?,selectedLocation: freezed == selectedLocation ? _self.selectedLocation : selectedLocation // ignore: cast_nullable_to_non_nullable
as CandidateLocation?,plan: freezed == plan ? _self.plan : plan // ignore: cast_nullable_to_non_nullable
as ObservationPlan?,trip: freezed == trip ? _self.trip : trip // ignore: cast_nullable_to_non_nullable
as Trip?,checklist: null == checklist ? _self.checklist : checklist // ignore: cast_nullable_to_non_nullable
as EquipmentChecklist,startedAt: freezed == startedAt ? _self.startedAt : startedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,runningSince: freezed == runningSince ? _self.runningSince : runningSince // ignore: cast_nullable_to_non_nullable
as DateTime?,elapsedSeconds: null == elapsedSeconds ? _self.elapsedSeconds : elapsedSeconds // ignore: cast_nullable_to_non_nullable
as int,results: null == results ? _self.results : results // ignore: cast_nullable_to_non_nullable
as List<SessionResult>,notes: null == notes ? _self.notes : notes // ignore: cast_nullable_to_non_nullable
as String,session: freezed == session ? _self.session : session // ignore: cast_nullable_to_non_nullable
as ObservationSession?,
  ));
}
/// Create a copy of ObservationMission
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$ObservationRequirementsCopyWith<$Res> get requirements {

  return $ObservationRequirementsCopyWith<$Res>(_self.requirements, (value) {
    return _then(_self.copyWith(requirements: value));
  });
}/// Create a copy of ObservationMission
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$EquipmentProfileCopyWith<$Res>? get equipment {
    if (_self.equipment == null) {
    return null;
  }

  return $EquipmentProfileCopyWith<$Res>(_self.equipment!, (value) {
    return _then(_self.copyWith(equipment: value));
  });
}/// Create a copy of ObservationMission
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$CandidateLocationCopyWith<$Res>? get selectedLocation {
    if (_self.selectedLocation == null) {
    return null;
  }

  return $CandidateLocationCopyWith<$Res>(_self.selectedLocation!, (value) {
    return _then(_self.copyWith(selectedLocation: value));
  });
}/// Create a copy of ObservationMission
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$ObservationPlanCopyWith<$Res>? get plan {
    if (_self.plan == null) {
    return null;
  }

  return $ObservationPlanCopyWith<$Res>(_self.plan!, (value) {
    return _then(_self.copyWith(plan: value));
  });
}/// Create a copy of ObservationMission
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$TripCopyWith<$Res>? get trip {
    if (_self.trip == null) {
    return null;
  }

  return $TripCopyWith<$Res>(_self.trip!, (value) {
    return _then(_self.copyWith(trip: value));
  });
}/// Create a copy of ObservationMission
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$EquipmentChecklistCopyWith<$Res> get checklist {

  return $EquipmentChecklistCopyWith<$Res>(_self.checklist, (value) {
    return _then(_self.copyWith(checklist: value));
  });
}/// Create a copy of ObservationMission
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$ObservationSessionCopyWith<$Res>? get session {
    if (_self.session == null) {
    return null;
  }

  return $ObservationSessionCopyWith<$Res>(_self.session!, (value) {
    return _then(_self.copyWith(session: value));
  });
}
}


/// Adds pattern-matching-related methods to [ObservationMission].
extension ObservationMissionPatterns on ObservationMission {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _ObservationMission value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _ObservationMission() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _ObservationMission value)  $default,){
final _that = this;
switch (_that) {
case _ObservationMission():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _ObservationMission value)?  $default,){
final _that = this;
switch (_that) {
case _ObservationMission() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  ObservationRequirements requirements,  MissionStatus status,  List<TargetRequest> targets,  EquipmentProfile? equipment,  CandidateLocation? selectedLocation,  ObservationPlan? plan,  Trip? trip,  EquipmentChecklist checklist,  DateTime? startedAt,  DateTime? runningSince,  int elapsedSeconds,  List<SessionResult> results,  String notes,  ObservationSession? session)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _ObservationMission() when $default != null:
return $default(_that.id,_that.requirements,_that.status,_that.targets,_that.equipment,_that.selectedLocation,_that.plan,_that.trip,_that.checklist,_that.startedAt,_that.runningSince,_that.elapsedSeconds,_that.results,_that.notes,_that.session);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  ObservationRequirements requirements,  MissionStatus status,  List<TargetRequest> targets,  EquipmentProfile? equipment,  CandidateLocation? selectedLocation,  ObservationPlan? plan,  Trip? trip,  EquipmentChecklist checklist,  DateTime? startedAt,  DateTime? runningSince,  int elapsedSeconds,  List<SessionResult> results,  String notes,  ObservationSession? session)  $default,) {final _that = this;
switch (_that) {
case _ObservationMission():
return $default(_that.id,_that.requirements,_that.status,_that.targets,_that.equipment,_that.selectedLocation,_that.plan,_that.trip,_that.checklist,_that.startedAt,_that.runningSince,_that.elapsedSeconds,_that.results,_that.notes,_that.session);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  ObservationRequirements requirements,  MissionStatus status,  List<TargetRequest> targets,  EquipmentProfile? equipment,  CandidateLocation? selectedLocation,  ObservationPlan? plan,  Trip? trip,  EquipmentChecklist checklist,  DateTime? startedAt,  DateTime? runningSince,  int elapsedSeconds,  List<SessionResult> results,  String notes,  ObservationSession? session)?  $default,) {final _that = this;
switch (_that) {
case _ObservationMission() when $default != null:
return $default(_that.id,_that.requirements,_that.status,_that.targets,_that.equipment,_that.selectedLocation,_that.plan,_that.trip,_that.checklist,_that.startedAt,_that.runningSince,_that.elapsedSeconds,_that.results,_that.notes,_that.session);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _ObservationMission implements ObservationMission {
  const _ObservationMission({required this.id, required this.requirements, this.status = MissionStatus.draft, final  List<TargetRequest> targets = const [], this.equipment, this.selectedLocation, this.plan, this.trip, this.checklist = const EquipmentChecklist(), this.startedAt, this.runningSince, this.elapsedSeconds = 0, final  List<SessionResult> results = const [], this.notes = '', this.session}): _targets = targets,_results = results;
  factory _ObservationMission.fromJson(Map<String, dynamic> json) => _$ObservationMissionFromJson(json);

@override final  String id;
@override final  ObservationRequirements requirements;
@override@JsonKey() final  MissionStatus status;
 final  List<TargetRequest> _targets;
@override@JsonKey() List<TargetRequest> get targets {
  if (_targets is EqualUnmodifiableListView) return _targets;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_targets);
}

@override final  EquipmentProfile? equipment;
@override final  CandidateLocation? selectedLocation;
@override final  ObservationPlan? plan;
@override final  Trip? trip;
@override@JsonKey() final  EquipmentChecklist checklist;
@override final  DateTime? startedAt;
@override final  DateTime? runningSince;
@override@JsonKey() final  int elapsedSeconds;
 final  List<SessionResult> _results;
@override@JsonKey() List<SessionResult> get results {
  if (_results is EqualUnmodifiableListView) return _results;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_results);
}

@override@JsonKey() final  String notes;
@override final  ObservationSession? session;

/// Create a copy of ObservationMission
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$ObservationMissionCopyWith<_ObservationMission> get copyWith => __$ObservationMissionCopyWithImpl<_ObservationMission>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$ObservationMissionToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _ObservationMission&&(identical(other.id, id) || other.id == id)&&(identical(other.requirements, requirements) || other.requirements == requirements)&&(identical(other.status, status) || other.status == status)&&const DeepCollectionEquality().equals(other._targets, _targets)&&(identical(other.equipment, equipment) || other.equipment == equipment)&&(identical(other.selectedLocation, selectedLocation) || other.selectedLocation == selectedLocation)&&(identical(other.plan, plan) || other.plan == plan)&&(identical(other.trip, trip) || other.trip == trip)&&(identical(other.checklist, checklist) || other.checklist == checklist)&&(identical(other.startedAt, startedAt) || other.startedAt == startedAt)&&(identical(other.runningSince, runningSince) || other.runningSince == runningSince)&&(identical(other.elapsedSeconds, elapsedSeconds) || other.elapsedSeconds == elapsedSeconds)&&const DeepCollectionEquality().equals(other._results, _results)&&(identical(other.notes, notes) || other.notes == notes)&&(identical(other.session, session) || other.session == session));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,requirements,status,const DeepCollectionEquality().hash(_targets),equipment,selectedLocation,plan,trip,checklist,startedAt,runningSince,elapsedSeconds,const DeepCollectionEquality().hash(_results),notes,session);

@override
String toString() {
  return 'ObservationMission(id: $id, requirements: $requirements, status: $status, targets: $targets, equipment: $equipment, selectedLocation: $selectedLocation, plan: $plan, trip: $trip, checklist: $checklist, startedAt: $startedAt, runningSince: $runningSince, elapsedSeconds: $elapsedSeconds, results: $results, notes: $notes, session: $session)';
}


}

/// @nodoc
abstract mixin class _$ObservationMissionCopyWith<$Res> implements $ObservationMissionCopyWith<$Res> {
  factory _$ObservationMissionCopyWith(_ObservationMission value, $Res Function(_ObservationMission) _then) = __$ObservationMissionCopyWithImpl;
@override @useResult
$Res call({
 String id, ObservationRequirements requirements, MissionStatus status, List<TargetRequest> targets, EquipmentProfile? equipment, CandidateLocation? selectedLocation, ObservationPlan? plan, Trip? trip, EquipmentChecklist checklist, DateTime? startedAt, DateTime? runningSince, int elapsedSeconds, List<SessionResult> results, String notes, ObservationSession? session
});


@override $ObservationRequirementsCopyWith<$Res> get requirements;@override $EquipmentProfileCopyWith<$Res>? get equipment;@override $CandidateLocationCopyWith<$Res>? get selectedLocation;@override $ObservationPlanCopyWith<$Res>? get plan;@override $TripCopyWith<$Res>? get trip;@override $EquipmentChecklistCopyWith<$Res> get checklist;@override $ObservationSessionCopyWith<$Res>? get session;

}
/// @nodoc
class __$ObservationMissionCopyWithImpl<$Res>
    implements _$ObservationMissionCopyWith<$Res> {
  __$ObservationMissionCopyWithImpl(this._self, this._then);

  final _ObservationMission _self;
  final $Res Function(_ObservationMission) _then;

/// Create a copy of ObservationMission
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? requirements = null,Object? status = null,Object? targets = null,Object? equipment = freezed,Object? selectedLocation = freezed,Object? plan = freezed,Object? trip = freezed,Object? checklist = null,Object? startedAt = freezed,Object? runningSince = freezed,Object? elapsedSeconds = null,Object? results = null,Object? notes = null,Object? session = freezed,}) {
  return _then(_ObservationMission(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,requirements: null == requirements ? _self.requirements : requirements // ignore: cast_nullable_to_non_nullable
as ObservationRequirements,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as MissionStatus,targets: null == targets ? _self._targets : targets // ignore: cast_nullable_to_non_nullable
as List<TargetRequest>,equipment: freezed == equipment ? _self.equipment : equipment // ignore: cast_nullable_to_non_nullable
as EquipmentProfile?,selectedLocation: freezed == selectedLocation ? _self.selectedLocation : selectedLocation // ignore: cast_nullable_to_non_nullable
as CandidateLocation?,plan: freezed == plan ? _self.plan : plan // ignore: cast_nullable_to_non_nullable
as ObservationPlan?,trip: freezed == trip ? _self.trip : trip // ignore: cast_nullable_to_non_nullable
as Trip?,checklist: null == checklist ? _self.checklist : checklist // ignore: cast_nullable_to_non_nullable
as EquipmentChecklist,startedAt: freezed == startedAt ? _self.startedAt : startedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,runningSince: freezed == runningSince ? _self.runningSince : runningSince // ignore: cast_nullable_to_non_nullable
as DateTime?,elapsedSeconds: null == elapsedSeconds ? _self.elapsedSeconds : elapsedSeconds // ignore: cast_nullable_to_non_nullable
as int,results: null == results ? _self._results : results // ignore: cast_nullable_to_non_nullable
as List<SessionResult>,notes: null == notes ? _self.notes : notes // ignore: cast_nullable_to_non_nullable
as String,session: freezed == session ? _self.session : session // ignore: cast_nullable_to_non_nullable
as ObservationSession?,
  ));
}

/// Create a copy of ObservationMission
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$ObservationRequirementsCopyWith<$Res> get requirements {

  return $ObservationRequirementsCopyWith<$Res>(_self.requirements, (value) {
    return _then(_self.copyWith(requirements: value));
  });
}/// Create a copy of ObservationMission
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$EquipmentProfileCopyWith<$Res>? get equipment {
    if (_self.equipment == null) {
    return null;
  }

  return $EquipmentProfileCopyWith<$Res>(_self.equipment!, (value) {
    return _then(_self.copyWith(equipment: value));
  });
}/// Create a copy of ObservationMission
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$CandidateLocationCopyWith<$Res>? get selectedLocation {
    if (_self.selectedLocation == null) {
    return null;
  }

  return $CandidateLocationCopyWith<$Res>(_self.selectedLocation!, (value) {
    return _then(_self.copyWith(selectedLocation: value));
  });
}/// Create a copy of ObservationMission
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$ObservationPlanCopyWith<$Res>? get plan {
    if (_self.plan == null) {
    return null;
  }

  return $ObservationPlanCopyWith<$Res>(_self.plan!, (value) {
    return _then(_self.copyWith(plan: value));
  });
}/// Create a copy of ObservationMission
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$TripCopyWith<$Res>? get trip {
    if (_self.trip == null) {
    return null;
  }

  return $TripCopyWith<$Res>(_self.trip!, (value) {
    return _then(_self.copyWith(trip: value));
  });
}/// Create a copy of ObservationMission
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$EquipmentChecklistCopyWith<$Res> get checklist {

  return $EquipmentChecklistCopyWith<$Res>(_self.checklist, (value) {
    return _then(_self.copyWith(checklist: value));
  });
}/// Create a copy of ObservationMission
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$ObservationSessionCopyWith<$Res>? get session {
    if (_self.session == null) {
    return null;
  }

  return $ObservationSessionCopyWith<$Res>(_self.session!, (value) {
    return _then(_self.copyWith(session: value));
  });
}
}


/// @nodoc
mixin _$CommunityPost {

 String get id; ObserverProfile get observer; DateTime get date; String get region; List<String> get targets; List<String> get equipment; int get minutes; String get description; List<String> get photos; Coordinates? get publicCoordinates;
/// Create a copy of CommunityPost
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$CommunityPostCopyWith<CommunityPost> get copyWith => _$CommunityPostCopyWithImpl<CommunityPost>(this as CommunityPost, _$identity);

  /// Serializes this CommunityPost to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is CommunityPost&&(identical(other.id, id) || other.id == id)&&(identical(other.observer, observer) || other.observer == observer)&&(identical(other.date, date) || other.date == date)&&(identical(other.region, region) || other.region == region)&&const DeepCollectionEquality().equals(other.targets, targets)&&const DeepCollectionEquality().equals(other.equipment, equipment)&&(identical(other.minutes, minutes) || other.minutes == minutes)&&(identical(other.description, description) || other.description == description)&&const DeepCollectionEquality().equals(other.photos, photos)&&(identical(other.publicCoordinates, publicCoordinates) || other.publicCoordinates == publicCoordinates));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,observer,date,region,const DeepCollectionEquality().hash(targets),const DeepCollectionEquality().hash(equipment),minutes,description,const DeepCollectionEquality().hash(photos),publicCoordinates);

@override
String toString() {
  return 'CommunityPost(id: $id, observer: $observer, date: $date, region: $region, targets: $targets, equipment: $equipment, minutes: $minutes, description: $description, photos: $photos, publicCoordinates: $publicCoordinates)';
}


}

/// @nodoc
abstract mixin class $CommunityPostCopyWith<$Res>  {
  factory $CommunityPostCopyWith(CommunityPost value, $Res Function(CommunityPost) _then) = _$CommunityPostCopyWithImpl;
@useResult
$Res call({
 String id, ObserverProfile observer, DateTime date, String region, List<String> targets, List<String> equipment, int minutes, String description, List<String> photos, Coordinates? publicCoordinates
});


$ObserverProfileCopyWith<$Res> get observer;$CoordinatesCopyWith<$Res>? get publicCoordinates;

}
/// @nodoc
class _$CommunityPostCopyWithImpl<$Res>
    implements $CommunityPostCopyWith<$Res> {
  _$CommunityPostCopyWithImpl(this._self, this._then);

  final CommunityPost _self;
  final $Res Function(CommunityPost) _then;

/// Create a copy of CommunityPost
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? observer = null,Object? date = null,Object? region = null,Object? targets = null,Object? equipment = null,Object? minutes = null,Object? description = null,Object? photos = null,Object? publicCoordinates = freezed,}) {
  return _then(_self.copyWith(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,observer: null == observer ? _self.observer : observer // ignore: cast_nullable_to_non_nullable
as ObserverProfile,date: null == date ? _self.date : date // ignore: cast_nullable_to_non_nullable
as DateTime,region: null == region ? _self.region : region // ignore: cast_nullable_to_non_nullable
as String,targets: null == targets ? _self.targets : targets // ignore: cast_nullable_to_non_nullable
as List<String>,equipment: null == equipment ? _self.equipment : equipment // ignore: cast_nullable_to_non_nullable
as List<String>,minutes: null == minutes ? _self.minutes : minutes // ignore: cast_nullable_to_non_nullable
as int,description: null == description ? _self.description : description // ignore: cast_nullable_to_non_nullable
as String,photos: null == photos ? _self.photos : photos // ignore: cast_nullable_to_non_nullable
as List<String>,publicCoordinates: freezed == publicCoordinates ? _self.publicCoordinates : publicCoordinates // ignore: cast_nullable_to_non_nullable
as Coordinates?,
  ));
}
/// Create a copy of CommunityPost
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$ObserverProfileCopyWith<$Res> get observer {

  return $ObserverProfileCopyWith<$Res>(_self.observer, (value) {
    return _then(_self.copyWith(observer: value));
  });
}/// Create a copy of CommunityPost
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$CoordinatesCopyWith<$Res>? get publicCoordinates {
    if (_self.publicCoordinates == null) {
    return null;
  }

  return $CoordinatesCopyWith<$Res>(_self.publicCoordinates!, (value) {
    return _then(_self.copyWith(publicCoordinates: value));
  });
}
}


/// Adds pattern-matching-related methods to [CommunityPost].
extension CommunityPostPatterns on CommunityPost {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _CommunityPost value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _CommunityPost() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _CommunityPost value)  $default,){
final _that = this;
switch (_that) {
case _CommunityPost():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _CommunityPost value)?  $default,){
final _that = this;
switch (_that) {
case _CommunityPost() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  ObserverProfile observer,  DateTime date,  String region,  List<String> targets,  List<String> equipment,  int minutes,  String description,  List<String> photos,  Coordinates? publicCoordinates)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _CommunityPost() when $default != null:
return $default(_that.id,_that.observer,_that.date,_that.region,_that.targets,_that.equipment,_that.minutes,_that.description,_that.photos,_that.publicCoordinates);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  ObserverProfile observer,  DateTime date,  String region,  List<String> targets,  List<String> equipment,  int minutes,  String description,  List<String> photos,  Coordinates? publicCoordinates)  $default,) {final _that = this;
switch (_that) {
case _CommunityPost():
return $default(_that.id,_that.observer,_that.date,_that.region,_that.targets,_that.equipment,_that.minutes,_that.description,_that.photos,_that.publicCoordinates);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  ObserverProfile observer,  DateTime date,  String region,  List<String> targets,  List<String> equipment,  int minutes,  String description,  List<String> photos,  Coordinates? publicCoordinates)?  $default,) {final _that = this;
switch (_that) {
case _CommunityPost() when $default != null:
return $default(_that.id,_that.observer,_that.date,_that.region,_that.targets,_that.equipment,_that.minutes,_that.description,_that.photos,_that.publicCoordinates);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _CommunityPost implements CommunityPost {
  const _CommunityPost({required this.id, required this.observer, required this.date, required this.region, required final  List<String> targets, required final  List<String> equipment, required this.minutes, required this.description, final  List<String> photos = const [], this.publicCoordinates}): _targets = targets,_equipment = equipment,_photos = photos;
  factory _CommunityPost.fromJson(Map<String, dynamic> json) => _$CommunityPostFromJson(json);

@override final  String id;
@override final  ObserverProfile observer;
@override final  DateTime date;
@override final  String region;
 final  List<String> _targets;
@override List<String> get targets {
  if (_targets is EqualUnmodifiableListView) return _targets;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_targets);
}

 final  List<String> _equipment;
@override List<String> get equipment {
  if (_equipment is EqualUnmodifiableListView) return _equipment;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_equipment);
}

@override final  int minutes;
@override final  String description;
 final  List<String> _photos;
@override@JsonKey() List<String> get photos {
  if (_photos is EqualUnmodifiableListView) return _photos;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_photos);
}

@override final  Coordinates? publicCoordinates;

/// Create a copy of CommunityPost
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$CommunityPostCopyWith<_CommunityPost> get copyWith => __$CommunityPostCopyWithImpl<_CommunityPost>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$CommunityPostToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _CommunityPost&&(identical(other.id, id) || other.id == id)&&(identical(other.observer, observer) || other.observer == observer)&&(identical(other.date, date) || other.date == date)&&(identical(other.region, region) || other.region == region)&&const DeepCollectionEquality().equals(other._targets, _targets)&&const DeepCollectionEquality().equals(other._equipment, _equipment)&&(identical(other.minutes, minutes) || other.minutes == minutes)&&(identical(other.description, description) || other.description == description)&&const DeepCollectionEquality().equals(other._photos, _photos)&&(identical(other.publicCoordinates, publicCoordinates) || other.publicCoordinates == publicCoordinates));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,observer,date,region,const DeepCollectionEquality().hash(_targets),const DeepCollectionEquality().hash(_equipment),minutes,description,const DeepCollectionEquality().hash(_photos),publicCoordinates);

@override
String toString() {
  return 'CommunityPost(id: $id, observer: $observer, date: $date, region: $region, targets: $targets, equipment: $equipment, minutes: $minutes, description: $description, photos: $photos, publicCoordinates: $publicCoordinates)';
}


}

/// @nodoc
abstract mixin class _$CommunityPostCopyWith<$Res> implements $CommunityPostCopyWith<$Res> {
  factory _$CommunityPostCopyWith(_CommunityPost value, $Res Function(_CommunityPost) _then) = __$CommunityPostCopyWithImpl;
@override @useResult
$Res call({
 String id, ObserverProfile observer, DateTime date, String region, List<String> targets, List<String> equipment, int minutes, String description, List<String> photos, Coordinates? publicCoordinates
});


@override $ObserverProfileCopyWith<$Res> get observer;@override $CoordinatesCopyWith<$Res>? get publicCoordinates;

}
/// @nodoc
class __$CommunityPostCopyWithImpl<$Res>
    implements _$CommunityPostCopyWith<$Res> {
  __$CommunityPostCopyWithImpl(this._self, this._then);

  final _CommunityPost _self;
  final $Res Function(_CommunityPost) _then;

/// Create a copy of CommunityPost
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? observer = null,Object? date = null,Object? region = null,Object? targets = null,Object? equipment = null,Object? minutes = null,Object? description = null,Object? photos = null,Object? publicCoordinates = freezed,}) {
  return _then(_CommunityPost(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,observer: null == observer ? _self.observer : observer // ignore: cast_nullable_to_non_nullable
as ObserverProfile,date: null == date ? _self.date : date // ignore: cast_nullable_to_non_nullable
as DateTime,region: null == region ? _self.region : region // ignore: cast_nullable_to_non_nullable
as String,targets: null == targets ? _self._targets : targets // ignore: cast_nullable_to_non_nullable
as List<String>,equipment: null == equipment ? _self._equipment : equipment // ignore: cast_nullable_to_non_nullable
as List<String>,minutes: null == minutes ? _self.minutes : minutes // ignore: cast_nullable_to_non_nullable
as int,description: null == description ? _self.description : description // ignore: cast_nullable_to_non_nullable
as String,photos: null == photos ? _self._photos : photos // ignore: cast_nullable_to_non_nullable
as List<String>,publicCoordinates: freezed == publicCoordinates ? _self.publicCoordinates : publicCoordinates // ignore: cast_nullable_to_non_nullable
as Coordinates?,
  ));
}

/// Create a copy of CommunityPost
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$ObserverProfileCopyWith<$Res> get observer {

  return $ObserverProfileCopyWith<$Res>(_self.observer, (value) {
    return _then(_self.copyWith(observer: value));
  });
}/// Create a copy of CommunityPost
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$CoordinatesCopyWith<$Res>? get publicCoordinates {
    if (_self.publicCoordinates == null) {
    return null;
  }

  return $CoordinatesCopyWith<$Res>(_self.publicCoordinates!, (value) {
    return _then(_self.copyWith(publicCoordinates: value));
  });
}
}


/// @nodoc
mixin _$FollowRelationship {

 String get observerId; DateTime get followedAt;
/// Create a copy of FollowRelationship
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$FollowRelationshipCopyWith<FollowRelationship> get copyWith => _$FollowRelationshipCopyWithImpl<FollowRelationship>(this as FollowRelationship, _$identity);

  /// Serializes this FollowRelationship to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is FollowRelationship&&(identical(other.observerId, observerId) || other.observerId == observerId)&&(identical(other.followedAt, followedAt) || other.followedAt == followedAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,observerId,followedAt);

@override
String toString() {
  return 'FollowRelationship(observerId: $observerId, followedAt: $followedAt)';
}


}

/// @nodoc
abstract mixin class $FollowRelationshipCopyWith<$Res>  {
  factory $FollowRelationshipCopyWith(FollowRelationship value, $Res Function(FollowRelationship) _then) = _$FollowRelationshipCopyWithImpl;
@useResult
$Res call({
 String observerId, DateTime followedAt
});




}
/// @nodoc
class _$FollowRelationshipCopyWithImpl<$Res>
    implements $FollowRelationshipCopyWith<$Res> {
  _$FollowRelationshipCopyWithImpl(this._self, this._then);

  final FollowRelationship _self;
  final $Res Function(FollowRelationship) _then;

/// Create a copy of FollowRelationship
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? observerId = null,Object? followedAt = null,}) {
  return _then(_self.copyWith(
observerId: null == observerId ? _self.observerId : observerId // ignore: cast_nullable_to_non_nullable
as String,followedAt: null == followedAt ? _self.followedAt : followedAt // ignore: cast_nullable_to_non_nullable
as DateTime,
  ));
}

}


/// Adds pattern-matching-related methods to [FollowRelationship].
extension FollowRelationshipPatterns on FollowRelationship {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _FollowRelationship value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _FollowRelationship() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _FollowRelationship value)  $default,){
final _that = this;
switch (_that) {
case _FollowRelationship():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _FollowRelationship value)?  $default,){
final _that = this;
switch (_that) {
case _FollowRelationship() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String observerId,  DateTime followedAt)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _FollowRelationship() when $default != null:
return $default(_that.observerId,_that.followedAt);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String observerId,  DateTime followedAt)  $default,) {final _that = this;
switch (_that) {
case _FollowRelationship():
return $default(_that.observerId,_that.followedAt);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String observerId,  DateTime followedAt)?  $default,) {final _that = this;
switch (_that) {
case _FollowRelationship() when $default != null:
return $default(_that.observerId,_that.followedAt);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _FollowRelationship implements FollowRelationship {
  const _FollowRelationship({required this.observerId, required this.followedAt});
  factory _FollowRelationship.fromJson(Map<String, dynamic> json) => _$FollowRelationshipFromJson(json);

@override final  String observerId;
@override final  DateTime followedAt;

/// Create a copy of FollowRelationship
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$FollowRelationshipCopyWith<_FollowRelationship> get copyWith => __$FollowRelationshipCopyWithImpl<_FollowRelationship>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$FollowRelationshipToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _FollowRelationship&&(identical(other.observerId, observerId) || other.observerId == observerId)&&(identical(other.followedAt, followedAt) || other.followedAt == followedAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,observerId,followedAt);

@override
String toString() {
  return 'FollowRelationship(observerId: $observerId, followedAt: $followedAt)';
}


}

/// @nodoc
abstract mixin class _$FollowRelationshipCopyWith<$Res> implements $FollowRelationshipCopyWith<$Res> {
  factory _$FollowRelationshipCopyWith(_FollowRelationship value, $Res Function(_FollowRelationship) _then) = __$FollowRelationshipCopyWithImpl;
@override @useResult
$Res call({
 String observerId, DateTime followedAt
});




}
/// @nodoc
class __$FollowRelationshipCopyWithImpl<$Res>
    implements _$FollowRelationshipCopyWith<$Res> {
  __$FollowRelationshipCopyWithImpl(this._self, this._then);

  final _FollowRelationship _self;
  final $Res Function(_FollowRelationship) _then;

/// Create a copy of FollowRelationship
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? observerId = null,Object? followedAt = null,}) {
  return _then(_FollowRelationship(
observerId: null == observerId ? _self.observerId : observerId // ignore: cast_nullable_to_non_nullable
as String,followedAt: null == followedAt ? _self.followedAt : followedAt // ignore: cast_nullable_to_non_nullable
as DateTime,
  ));
}


}


/// @nodoc
mixin _$AIActionProposal {

 AssistantAction get action; String get label; String? get missionId; String? get targetId; Priority? get priority;
/// Create a copy of AIActionProposal
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$AIActionProposalCopyWith<AIActionProposal> get copyWith => _$AIActionProposalCopyWithImpl<AIActionProposal>(this as AIActionProposal, _$identity);

  /// Serializes this AIActionProposal to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is AIActionProposal&&(identical(other.action, action) || other.action == action)&&(identical(other.label, label) || other.label == label)&&(identical(other.missionId, missionId) || other.missionId == missionId)&&(identical(other.targetId, targetId) || other.targetId == targetId)&&(identical(other.priority, priority) || other.priority == priority));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,action,label,missionId,targetId,priority);

@override
String toString() {
  return 'AIActionProposal(action: $action, label: $label, missionId: $missionId, targetId: $targetId, priority: $priority)';
}


}

/// @nodoc
abstract mixin class $AIActionProposalCopyWith<$Res>  {
  factory $AIActionProposalCopyWith(AIActionProposal value, $Res Function(AIActionProposal) _then) = _$AIActionProposalCopyWithImpl;
@useResult
$Res call({
 AssistantAction action, String label, String? missionId, String? targetId, Priority? priority
});




}
/// @nodoc
class _$AIActionProposalCopyWithImpl<$Res>
    implements $AIActionProposalCopyWith<$Res> {
  _$AIActionProposalCopyWithImpl(this._self, this._then);

  final AIActionProposal _self;
  final $Res Function(AIActionProposal) _then;

/// Create a copy of AIActionProposal
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? action = null,Object? label = null,Object? missionId = freezed,Object? targetId = freezed,Object? priority = freezed,}) {
  return _then(_self.copyWith(
action: null == action ? _self.action : action // ignore: cast_nullable_to_non_nullable
as AssistantAction,label: null == label ? _self.label : label // ignore: cast_nullable_to_non_nullable
as String,missionId: freezed == missionId ? _self.missionId : missionId // ignore: cast_nullable_to_non_nullable
as String?,targetId: freezed == targetId ? _self.targetId : targetId // ignore: cast_nullable_to_non_nullable
as String?,priority: freezed == priority ? _self.priority : priority // ignore: cast_nullable_to_non_nullable
as Priority?,
  ));
}

}


/// Adds pattern-matching-related methods to [AIActionProposal].
extension AIActionProposalPatterns on AIActionProposal {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _AIActionProposal value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _AIActionProposal() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _AIActionProposal value)  $default,){
final _that = this;
switch (_that) {
case _AIActionProposal():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _AIActionProposal value)?  $default,){
final _that = this;
switch (_that) {
case _AIActionProposal() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( AssistantAction action,  String label,  String? missionId,  String? targetId,  Priority? priority)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _AIActionProposal() when $default != null:
return $default(_that.action,_that.label,_that.missionId,_that.targetId,_that.priority);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( AssistantAction action,  String label,  String? missionId,  String? targetId,  Priority? priority)  $default,) {final _that = this;
switch (_that) {
case _AIActionProposal():
return $default(_that.action,_that.label,_that.missionId,_that.targetId,_that.priority);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( AssistantAction action,  String label,  String? missionId,  String? targetId,  Priority? priority)?  $default,) {final _that = this;
switch (_that) {
case _AIActionProposal() when $default != null:
return $default(_that.action,_that.label,_that.missionId,_that.targetId,_that.priority);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _AIActionProposal implements AIActionProposal {
  const _AIActionProposal({required this.action, required this.label, this.missionId, this.targetId, this.priority});
  factory _AIActionProposal.fromJson(Map<String, dynamic> json) => _$AIActionProposalFromJson(json);

@override final  AssistantAction action;
@override final  String label;
@override final  String? missionId;
@override final  String? targetId;
@override final  Priority? priority;

/// Create a copy of AIActionProposal
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$AIActionProposalCopyWith<_AIActionProposal> get copyWith => __$AIActionProposalCopyWithImpl<_AIActionProposal>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$AIActionProposalToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _AIActionProposal&&(identical(other.action, action) || other.action == action)&&(identical(other.label, label) || other.label == label)&&(identical(other.missionId, missionId) || other.missionId == missionId)&&(identical(other.targetId, targetId) || other.targetId == targetId)&&(identical(other.priority, priority) || other.priority == priority));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,action,label,missionId,targetId,priority);

@override
String toString() {
  return 'AIActionProposal(action: $action, label: $label, missionId: $missionId, targetId: $targetId, priority: $priority)';
}


}

/// @nodoc
abstract mixin class _$AIActionProposalCopyWith<$Res> implements $AIActionProposalCopyWith<$Res> {
  factory _$AIActionProposalCopyWith(_AIActionProposal value, $Res Function(_AIActionProposal) _then) = __$AIActionProposalCopyWithImpl;
@override @useResult
$Res call({
 AssistantAction action, String label, String? missionId, String? targetId, Priority? priority
});




}
/// @nodoc
class __$AIActionProposalCopyWithImpl<$Res>
    implements _$AIActionProposalCopyWith<$Res> {
  __$AIActionProposalCopyWithImpl(this._self, this._then);

  final _AIActionProposal _self;
  final $Res Function(_AIActionProposal) _then;

/// Create a copy of AIActionProposal
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? action = null,Object? label = null,Object? missionId = freezed,Object? targetId = freezed,Object? priority = freezed,}) {
  return _then(_AIActionProposal(
action: null == action ? _self.action : action // ignore: cast_nullable_to_non_nullable
as AssistantAction,label: null == label ? _self.label : label // ignore: cast_nullable_to_non_nullable
as String,missionId: freezed == missionId ? _self.missionId : missionId // ignore: cast_nullable_to_non_nullable
as String?,targetId: freezed == targetId ? _self.targetId : targetId // ignore: cast_nullable_to_non_nullable
as String?,priority: freezed == priority ? _self.priority : priority // ignore: cast_nullable_to_non_nullable
as Priority?,
  ));
}


}


/// @nodoc
mixin _$AIMessage {

 String get text; bool get fromUser; DateTime get sentAt; AIActionProposal? get proposal;
/// Create a copy of AIMessage
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$AIMessageCopyWith<AIMessage> get copyWith => _$AIMessageCopyWithImpl<AIMessage>(this as AIMessage, _$identity);

  /// Serializes this AIMessage to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is AIMessage&&(identical(other.text, text) || other.text == text)&&(identical(other.fromUser, fromUser) || other.fromUser == fromUser)&&(identical(other.sentAt, sentAt) || other.sentAt == sentAt)&&(identical(other.proposal, proposal) || other.proposal == proposal));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,text,fromUser,sentAt,proposal);

@override
String toString() {
  return 'AIMessage(text: $text, fromUser: $fromUser, sentAt: $sentAt, proposal: $proposal)';
}


}

/// @nodoc
abstract mixin class $AIMessageCopyWith<$Res>  {
  factory $AIMessageCopyWith(AIMessage value, $Res Function(AIMessage) _then) = _$AIMessageCopyWithImpl;
@useResult
$Res call({
 String text, bool fromUser, DateTime sentAt, AIActionProposal? proposal
});


$AIActionProposalCopyWith<$Res>? get proposal;

}
/// @nodoc
class _$AIMessageCopyWithImpl<$Res>
    implements $AIMessageCopyWith<$Res> {
  _$AIMessageCopyWithImpl(this._self, this._then);

  final AIMessage _self;
  final $Res Function(AIMessage) _then;

/// Create a copy of AIMessage
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? text = null,Object? fromUser = null,Object? sentAt = null,Object? proposal = freezed,}) {
  return _then(_self.copyWith(
text: null == text ? _self.text : text // ignore: cast_nullable_to_non_nullable
as String,fromUser: null == fromUser ? _self.fromUser : fromUser // ignore: cast_nullable_to_non_nullable
as bool,sentAt: null == sentAt ? _self.sentAt : sentAt // ignore: cast_nullable_to_non_nullable
as DateTime,proposal: freezed == proposal ? _self.proposal : proposal // ignore: cast_nullable_to_non_nullable
as AIActionProposal?,
  ));
}
/// Create a copy of AIMessage
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$AIActionProposalCopyWith<$Res>? get proposal {
    if (_self.proposal == null) {
    return null;
  }

  return $AIActionProposalCopyWith<$Res>(_self.proposal!, (value) {
    return _then(_self.copyWith(proposal: value));
  });
}
}


/// Adds pattern-matching-related methods to [AIMessage].
extension AIMessagePatterns on AIMessage {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _AIMessage value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _AIMessage() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _AIMessage value)  $default,){
final _that = this;
switch (_that) {
case _AIMessage():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _AIMessage value)?  $default,){
final _that = this;
switch (_that) {
case _AIMessage() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String text,  bool fromUser,  DateTime sentAt,  AIActionProposal? proposal)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _AIMessage() when $default != null:
return $default(_that.text,_that.fromUser,_that.sentAt,_that.proposal);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String text,  bool fromUser,  DateTime sentAt,  AIActionProposal? proposal)  $default,) {final _that = this;
switch (_that) {
case _AIMessage():
return $default(_that.text,_that.fromUser,_that.sentAt,_that.proposal);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String text,  bool fromUser,  DateTime sentAt,  AIActionProposal? proposal)?  $default,) {final _that = this;
switch (_that) {
case _AIMessage() when $default != null:
return $default(_that.text,_that.fromUser,_that.sentAt,_that.proposal);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _AIMessage implements AIMessage {
  const _AIMessage({required this.text, required this.fromUser, required this.sentAt, this.proposal});
  factory _AIMessage.fromJson(Map<String, dynamic> json) => _$AIMessageFromJson(json);

@override final  String text;
@override final  bool fromUser;
@override final  DateTime sentAt;
@override final  AIActionProposal? proposal;

/// Create a copy of AIMessage
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$AIMessageCopyWith<_AIMessage> get copyWith => __$AIMessageCopyWithImpl<_AIMessage>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$AIMessageToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _AIMessage&&(identical(other.text, text) || other.text == text)&&(identical(other.fromUser, fromUser) || other.fromUser == fromUser)&&(identical(other.sentAt, sentAt) || other.sentAt == sentAt)&&(identical(other.proposal, proposal) || other.proposal == proposal));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,text,fromUser,sentAt,proposal);

@override
String toString() {
  return 'AIMessage(text: $text, fromUser: $fromUser, sentAt: $sentAt, proposal: $proposal)';
}


}

/// @nodoc
abstract mixin class _$AIMessageCopyWith<$Res> implements $AIMessageCopyWith<$Res> {
  factory _$AIMessageCopyWith(_AIMessage value, $Res Function(_AIMessage) _then) = __$AIMessageCopyWithImpl;
@override @useResult
$Res call({
 String text, bool fromUser, DateTime sentAt, AIActionProposal? proposal
});


@override $AIActionProposalCopyWith<$Res>? get proposal;

}
/// @nodoc
class __$AIMessageCopyWithImpl<$Res>
    implements _$AIMessageCopyWith<$Res> {
  __$AIMessageCopyWithImpl(this._self, this._then);

  final _AIMessage _self;
  final $Res Function(_AIMessage) _then;

/// Create a copy of AIMessage
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? text = null,Object? fromUser = null,Object? sentAt = null,Object? proposal = freezed,}) {
  return _then(_AIMessage(
text: null == text ? _self.text : text // ignore: cast_nullable_to_non_nullable
as String,fromUser: null == fromUser ? _self.fromUser : fromUser // ignore: cast_nullable_to_non_nullable
as bool,sentAt: null == sentAt ? _self.sentAt : sentAt // ignore: cast_nullable_to_non_nullable
as DateTime,proposal: freezed == proposal ? _self.proposal : proposal // ignore: cast_nullable_to_non_nullable
as AIActionProposal?,
  ));
}

/// Create a copy of AIMessage
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$AIActionProposalCopyWith<$Res>? get proposal {
    if (_self.proposal == null) {
    return null;
  }

  return $AIActionProposalCopyWith<$Res>(_self.proposal!, (value) {
    return _then(_self.copyWith(proposal: value));
  });
}
}


/// @nodoc
mixin _$ObserverSettings {

 bool get imperial; bool get notifications; bool get nightMode; bool get shareCoordinates; DemoScenario get scenario;
/// Create a copy of ObserverSettings
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ObserverSettingsCopyWith<ObserverSettings> get copyWith => _$ObserverSettingsCopyWithImpl<ObserverSettings>(this as ObserverSettings, _$identity);

  /// Serializes this ObserverSettings to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ObserverSettings&&(identical(other.imperial, imperial) || other.imperial == imperial)&&(identical(other.notifications, notifications) || other.notifications == notifications)&&(identical(other.nightMode, nightMode) || other.nightMode == nightMode)&&(identical(other.shareCoordinates, shareCoordinates) || other.shareCoordinates == shareCoordinates)&&(identical(other.scenario, scenario) || other.scenario == scenario));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,imperial,notifications,nightMode,shareCoordinates,scenario);

@override
String toString() {
  return 'ObserverSettings(imperial: $imperial, notifications: $notifications, nightMode: $nightMode, shareCoordinates: $shareCoordinates, scenario: $scenario)';
}


}

/// @nodoc
abstract mixin class $ObserverSettingsCopyWith<$Res>  {
  factory $ObserverSettingsCopyWith(ObserverSettings value, $Res Function(ObserverSettings) _then) = _$ObserverSettingsCopyWithImpl;
@useResult
$Res call({
 bool imperial, bool notifications, bool nightMode, bool shareCoordinates, DemoScenario scenario
});




}
/// @nodoc
class _$ObserverSettingsCopyWithImpl<$Res>
    implements $ObserverSettingsCopyWith<$Res> {
  _$ObserverSettingsCopyWithImpl(this._self, this._then);

  final ObserverSettings _self;
  final $Res Function(ObserverSettings) _then;

/// Create a copy of ObserverSettings
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? imperial = null,Object? notifications = null,Object? nightMode = null,Object? shareCoordinates = null,Object? scenario = null,}) {
  return _then(_self.copyWith(
imperial: null == imperial ? _self.imperial : imperial // ignore: cast_nullable_to_non_nullable
as bool,notifications: null == notifications ? _self.notifications : notifications // ignore: cast_nullable_to_non_nullable
as bool,nightMode: null == nightMode ? _self.nightMode : nightMode // ignore: cast_nullable_to_non_nullable
as bool,shareCoordinates: null == shareCoordinates ? _self.shareCoordinates : shareCoordinates // ignore: cast_nullable_to_non_nullable
as bool,scenario: null == scenario ? _self.scenario : scenario // ignore: cast_nullable_to_non_nullable
as DemoScenario,
  ));
}

}


/// Adds pattern-matching-related methods to [ObserverSettings].
extension ObserverSettingsPatterns on ObserverSettings {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _ObserverSettings value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _ObserverSettings() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _ObserverSettings value)  $default,){
final _that = this;
switch (_that) {
case _ObserverSettings():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _ObserverSettings value)?  $default,){
final _that = this;
switch (_that) {
case _ObserverSettings() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( bool imperial,  bool notifications,  bool nightMode,  bool shareCoordinates,  DemoScenario scenario)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _ObserverSettings() when $default != null:
return $default(_that.imperial,_that.notifications,_that.nightMode,_that.shareCoordinates,_that.scenario);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( bool imperial,  bool notifications,  bool nightMode,  bool shareCoordinates,  DemoScenario scenario)  $default,) {final _that = this;
switch (_that) {
case _ObserverSettings():
return $default(_that.imperial,_that.notifications,_that.nightMode,_that.shareCoordinates,_that.scenario);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( bool imperial,  bool notifications,  bool nightMode,  bool shareCoordinates,  DemoScenario scenario)?  $default,) {final _that = this;
switch (_that) {
case _ObserverSettings() when $default != null:
return $default(_that.imperial,_that.notifications,_that.nightMode,_that.shareCoordinates,_that.scenario);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _ObserverSettings implements ObserverSettings {
  const _ObserverSettings({this.imperial = false, this.notifications = false, this.nightMode = false, this.shareCoordinates = false, this.scenario = DemoScenario.successful});
  factory _ObserverSettings.fromJson(Map<String, dynamic> json) => _$ObserverSettingsFromJson(json);

@override@JsonKey() final  bool imperial;
@override@JsonKey() final  bool notifications;
@override@JsonKey() final  bool nightMode;
@override@JsonKey() final  bool shareCoordinates;
@override@JsonKey() final  DemoScenario scenario;

/// Create a copy of ObserverSettings
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$ObserverSettingsCopyWith<_ObserverSettings> get copyWith => __$ObserverSettingsCopyWithImpl<_ObserverSettings>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$ObserverSettingsToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _ObserverSettings&&(identical(other.imperial, imperial) || other.imperial == imperial)&&(identical(other.notifications, notifications) || other.notifications == notifications)&&(identical(other.nightMode, nightMode) || other.nightMode == nightMode)&&(identical(other.shareCoordinates, shareCoordinates) || other.shareCoordinates == shareCoordinates)&&(identical(other.scenario, scenario) || other.scenario == scenario));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,imperial,notifications,nightMode,shareCoordinates,scenario);

@override
String toString() {
  return 'ObserverSettings(imperial: $imperial, notifications: $notifications, nightMode: $nightMode, shareCoordinates: $shareCoordinates, scenario: $scenario)';
}


}

/// @nodoc
abstract mixin class _$ObserverSettingsCopyWith<$Res> implements $ObserverSettingsCopyWith<$Res> {
  factory _$ObserverSettingsCopyWith(_ObserverSettings value, $Res Function(_ObserverSettings) _then) = __$ObserverSettingsCopyWithImpl;
@override @useResult
$Res call({
 bool imperial, bool notifications, bool nightMode, bool shareCoordinates, DemoScenario scenario
});




}
/// @nodoc
class __$ObserverSettingsCopyWithImpl<$Res>
    implements _$ObserverSettingsCopyWith<$Res> {
  __$ObserverSettingsCopyWithImpl(this._self, this._then);

  final _ObserverSettings _self;
  final $Res Function(_ObserverSettings) _then;

/// Create a copy of ObserverSettings
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? imperial = null,Object? notifications = null,Object? nightMode = null,Object? shareCoordinates = null,Object? scenario = null,}) {
  return _then(_ObserverSettings(
imperial: null == imperial ? _self.imperial : imperial // ignore: cast_nullable_to_non_nullable
as bool,notifications: null == notifications ? _self.notifications : notifications // ignore: cast_nullable_to_non_nullable
as bool,nightMode: null == nightMode ? _self.nightMode : nightMode // ignore: cast_nullable_to_non_nullable
as bool,shareCoordinates: null == shareCoordinates ? _self.shareCoordinates : shareCoordinates // ignore: cast_nullable_to_non_nullable
as bool,scenario: null == scenario ? _self.scenario : scenario // ignore: cast_nullable_to_non_nullable
as DemoScenario,
  ));
}


}


/// @nodoc
mixin _$ObserverWorkspace {

 ObserverProfile get profile; ObserverSettings get settings; bool get signedIn; List<Equipment> get equipment; List<EquipmentProfile> get profiles; List<ObservationMission> get missions; List<CommunityPost> get posts; List<FollowRelationship> get follows;
/// Create a copy of ObserverWorkspace
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ObserverWorkspaceCopyWith<ObserverWorkspace> get copyWith => _$ObserverWorkspaceCopyWithImpl<ObserverWorkspace>(this as ObserverWorkspace, _$identity);

  /// Serializes this ObserverWorkspace to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ObserverWorkspace&&(identical(other.profile, profile) || other.profile == profile)&&(identical(other.settings, settings) || other.settings == settings)&&(identical(other.signedIn, signedIn) || other.signedIn == signedIn)&&const DeepCollectionEquality().equals(other.equipment, equipment)&&const DeepCollectionEquality().equals(other.profiles, profiles)&&const DeepCollectionEquality().equals(other.missions, missions)&&const DeepCollectionEquality().equals(other.posts, posts)&&const DeepCollectionEquality().equals(other.follows, follows));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,profile,settings,signedIn,const DeepCollectionEquality().hash(equipment),const DeepCollectionEquality().hash(profiles),const DeepCollectionEquality().hash(missions),const DeepCollectionEquality().hash(posts),const DeepCollectionEquality().hash(follows));

@override
String toString() {
  return 'ObserverWorkspace(profile: $profile, settings: $settings, signedIn: $signedIn, equipment: $equipment, profiles: $profiles, missions: $missions, posts: $posts, follows: $follows)';
}


}

/// @nodoc
abstract mixin class $ObserverWorkspaceCopyWith<$Res>  {
  factory $ObserverWorkspaceCopyWith(ObserverWorkspace value, $Res Function(ObserverWorkspace) _then) = _$ObserverWorkspaceCopyWithImpl;
@useResult
$Res call({
 ObserverProfile profile, ObserverSettings settings, bool signedIn, List<Equipment> equipment, List<EquipmentProfile> profiles, List<ObservationMission> missions, List<CommunityPost> posts, List<FollowRelationship> follows
});


$ObserverProfileCopyWith<$Res> get profile;$ObserverSettingsCopyWith<$Res> get settings;

}
/// @nodoc
class _$ObserverWorkspaceCopyWithImpl<$Res>
    implements $ObserverWorkspaceCopyWith<$Res> {
  _$ObserverWorkspaceCopyWithImpl(this._self, this._then);

  final ObserverWorkspace _self;
  final $Res Function(ObserverWorkspace) _then;

/// Create a copy of ObserverWorkspace
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? profile = null,Object? settings = null,Object? signedIn = null,Object? equipment = null,Object? profiles = null,Object? missions = null,Object? posts = null,Object? follows = null,}) {
  return _then(_self.copyWith(
profile: null == profile ? _self.profile : profile // ignore: cast_nullable_to_non_nullable
as ObserverProfile,settings: null == settings ? _self.settings : settings // ignore: cast_nullable_to_non_nullable
as ObserverSettings,signedIn: null == signedIn ? _self.signedIn : signedIn // ignore: cast_nullable_to_non_nullable
as bool,equipment: null == equipment ? _self.equipment : equipment // ignore: cast_nullable_to_non_nullable
as List<Equipment>,profiles: null == profiles ? _self.profiles : profiles // ignore: cast_nullable_to_non_nullable
as List<EquipmentProfile>,missions: null == missions ? _self.missions : missions // ignore: cast_nullable_to_non_nullable
as List<ObservationMission>,posts: null == posts ? _self.posts : posts // ignore: cast_nullable_to_non_nullable
as List<CommunityPost>,follows: null == follows ? _self.follows : follows // ignore: cast_nullable_to_non_nullable
as List<FollowRelationship>,
  ));
}
/// Create a copy of ObserverWorkspace
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$ObserverProfileCopyWith<$Res> get profile {

  return $ObserverProfileCopyWith<$Res>(_self.profile, (value) {
    return _then(_self.copyWith(profile: value));
  });
}/// Create a copy of ObserverWorkspace
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$ObserverSettingsCopyWith<$Res> get settings {

  return $ObserverSettingsCopyWith<$Res>(_self.settings, (value) {
    return _then(_self.copyWith(settings: value));
  });
}
}


/// Adds pattern-matching-related methods to [ObserverWorkspace].
extension ObserverWorkspacePatterns on ObserverWorkspace {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _ObserverWorkspace value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _ObserverWorkspace() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _ObserverWorkspace value)  $default,){
final _that = this;
switch (_that) {
case _ObserverWorkspace():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _ObserverWorkspace value)?  $default,){
final _that = this;
switch (_that) {
case _ObserverWorkspace() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( ObserverProfile profile,  ObserverSettings settings,  bool signedIn,  List<Equipment> equipment,  List<EquipmentProfile> profiles,  List<ObservationMission> missions,  List<CommunityPost> posts,  List<FollowRelationship> follows)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _ObserverWorkspace() when $default != null:
return $default(_that.profile,_that.settings,_that.signedIn,_that.equipment,_that.profiles,_that.missions,_that.posts,_that.follows);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( ObserverProfile profile,  ObserverSettings settings,  bool signedIn,  List<Equipment> equipment,  List<EquipmentProfile> profiles,  List<ObservationMission> missions,  List<CommunityPost> posts,  List<FollowRelationship> follows)  $default,) {final _that = this;
switch (_that) {
case _ObserverWorkspace():
return $default(_that.profile,_that.settings,_that.signedIn,_that.equipment,_that.profiles,_that.missions,_that.posts,_that.follows);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( ObserverProfile profile,  ObserverSettings settings,  bool signedIn,  List<Equipment> equipment,  List<EquipmentProfile> profiles,  List<ObservationMission> missions,  List<CommunityPost> posts,  List<FollowRelationship> follows)?  $default,) {final _that = this;
switch (_that) {
case _ObserverWorkspace() when $default != null:
return $default(_that.profile,_that.settings,_that.signedIn,_that.equipment,_that.profiles,_that.missions,_that.posts,_that.follows);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _ObserverWorkspace implements ObserverWorkspace {
  const _ObserverWorkspace({required this.profile, this.settings = const ObserverSettings(), this.signedIn = true, final  List<Equipment> equipment = const [], final  List<EquipmentProfile> profiles = const [], final  List<ObservationMission> missions = const [], final  List<CommunityPost> posts = const [], final  List<FollowRelationship> follows = const []}): _equipment = equipment,_profiles = profiles,_missions = missions,_posts = posts,_follows = follows;
  factory _ObserverWorkspace.fromJson(Map<String, dynamic> json) => _$ObserverWorkspaceFromJson(json);

@override final  ObserverProfile profile;
@override@JsonKey() final  ObserverSettings settings;
@override@JsonKey() final  bool signedIn;
 final  List<Equipment> _equipment;
@override@JsonKey() List<Equipment> get equipment {
  if (_equipment is EqualUnmodifiableListView) return _equipment;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_equipment);
}

 final  List<EquipmentProfile> _profiles;
@override@JsonKey() List<EquipmentProfile> get profiles {
  if (_profiles is EqualUnmodifiableListView) return _profiles;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_profiles);
}

 final  List<ObservationMission> _missions;
@override@JsonKey() List<ObservationMission> get missions {
  if (_missions is EqualUnmodifiableListView) return _missions;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_missions);
}

 final  List<CommunityPost> _posts;
@override@JsonKey() List<CommunityPost> get posts {
  if (_posts is EqualUnmodifiableListView) return _posts;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_posts);
}

 final  List<FollowRelationship> _follows;
@override@JsonKey() List<FollowRelationship> get follows {
  if (_follows is EqualUnmodifiableListView) return _follows;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_follows);
}


/// Create a copy of ObserverWorkspace
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$ObserverWorkspaceCopyWith<_ObserverWorkspace> get copyWith => __$ObserverWorkspaceCopyWithImpl<_ObserverWorkspace>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$ObserverWorkspaceToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _ObserverWorkspace&&(identical(other.profile, profile) || other.profile == profile)&&(identical(other.settings, settings) || other.settings == settings)&&(identical(other.signedIn, signedIn) || other.signedIn == signedIn)&&const DeepCollectionEquality().equals(other._equipment, _equipment)&&const DeepCollectionEquality().equals(other._profiles, _profiles)&&const DeepCollectionEquality().equals(other._missions, _missions)&&const DeepCollectionEquality().equals(other._posts, _posts)&&const DeepCollectionEquality().equals(other._follows, _follows));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,profile,settings,signedIn,const DeepCollectionEquality().hash(_equipment),const DeepCollectionEquality().hash(_profiles),const DeepCollectionEquality().hash(_missions),const DeepCollectionEquality().hash(_posts),const DeepCollectionEquality().hash(_follows));

@override
String toString() {
  return 'ObserverWorkspace(profile: $profile, settings: $settings, signedIn: $signedIn, equipment: $equipment, profiles: $profiles, missions: $missions, posts: $posts, follows: $follows)';
}


}

/// @nodoc
abstract mixin class _$ObserverWorkspaceCopyWith<$Res> implements $ObserverWorkspaceCopyWith<$Res> {
  factory _$ObserverWorkspaceCopyWith(_ObserverWorkspace value, $Res Function(_ObserverWorkspace) _then) = __$ObserverWorkspaceCopyWithImpl;
@override @useResult
$Res call({
 ObserverProfile profile, ObserverSettings settings, bool signedIn, List<Equipment> equipment, List<EquipmentProfile> profiles, List<ObservationMission> missions, List<CommunityPost> posts, List<FollowRelationship> follows
});


@override $ObserverProfileCopyWith<$Res> get profile;@override $ObserverSettingsCopyWith<$Res> get settings;

}
/// @nodoc
class __$ObserverWorkspaceCopyWithImpl<$Res>
    implements _$ObserverWorkspaceCopyWith<$Res> {
  __$ObserverWorkspaceCopyWithImpl(this._self, this._then);

  final _ObserverWorkspace _self;
  final $Res Function(_ObserverWorkspace) _then;

/// Create a copy of ObserverWorkspace
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? profile = null,Object? settings = null,Object? signedIn = null,Object? equipment = null,Object? profiles = null,Object? missions = null,Object? posts = null,Object? follows = null,}) {
  return _then(_ObserverWorkspace(
profile: null == profile ? _self.profile : profile // ignore: cast_nullable_to_non_nullable
as ObserverProfile,settings: null == settings ? _self.settings : settings // ignore: cast_nullable_to_non_nullable
as ObserverSettings,signedIn: null == signedIn ? _self.signedIn : signedIn // ignore: cast_nullable_to_non_nullable
as bool,equipment: null == equipment ? _self._equipment : equipment // ignore: cast_nullable_to_non_nullable
as List<Equipment>,profiles: null == profiles ? _self._profiles : profiles // ignore: cast_nullable_to_non_nullable
as List<EquipmentProfile>,missions: null == missions ? _self._missions : missions // ignore: cast_nullable_to_non_nullable
as List<ObservationMission>,posts: null == posts ? _self._posts : posts // ignore: cast_nullable_to_non_nullable
as List<CommunityPost>,follows: null == follows ? _self._follows : follows // ignore: cast_nullable_to_non_nullable
as List<FollowRelationship>,
  ));
}

/// Create a copy of ObserverWorkspace
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$ObserverProfileCopyWith<$Res> get profile {

  return $ObserverProfileCopyWith<$Res>(_self.profile, (value) {
    return _then(_self.copyWith(profile: value));
  });
}/// Create a copy of ObserverWorkspace
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$ObserverSettingsCopyWith<$Res> get settings {

  return $ObserverSettingsCopyWith<$Res>(_self.settings, (value) {
    return _then(_self.copyWith(settings: value));
  });
}
}


/// @nodoc
mixin _$ObservationWindow {

 DateTime get start; DateTime get end;
/// Create a copy of ObservationWindow
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ObservationWindowCopyWith<ObservationWindow> get copyWith => _$ObservationWindowCopyWithImpl<ObservationWindow>(this as ObservationWindow, _$identity);

  /// Serializes this ObservationWindow to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ObservationWindow&&(identical(other.start, start) || other.start == start)&&(identical(other.end, end) || other.end == end));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,start,end);

@override
String toString() {
  return 'ObservationWindow(start: $start, end: $end)';
}


}

/// @nodoc
abstract mixin class $ObservationWindowCopyWith<$Res>  {
  factory $ObservationWindowCopyWith(ObservationWindow value, $Res Function(ObservationWindow) _then) = _$ObservationWindowCopyWithImpl;
@useResult
$Res call({
 DateTime start, DateTime end
});




}
/// @nodoc
class _$ObservationWindowCopyWithImpl<$Res>
    implements $ObservationWindowCopyWith<$Res> {
  _$ObservationWindowCopyWithImpl(this._self, this._then);

  final ObservationWindow _self;
  final $Res Function(ObservationWindow) _then;

/// Create a copy of ObservationWindow
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? start = null,Object? end = null,}) {
  return _then(_self.copyWith(
start: null == start ? _self.start : start // ignore: cast_nullable_to_non_nullable
as DateTime,end: null == end ? _self.end : end // ignore: cast_nullable_to_non_nullable
as DateTime,
  ));
}

}


/// Adds pattern-matching-related methods to [ObservationWindow].
extension ObservationWindowPatterns on ObservationWindow {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _ObservationWindow value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _ObservationWindow() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _ObservationWindow value)  $default,){
final _that = this;
switch (_that) {
case _ObservationWindow():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _ObservationWindow value)?  $default,){
final _that = this;
switch (_that) {
case _ObservationWindow() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( DateTime start,  DateTime end)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _ObservationWindow() when $default != null:
return $default(_that.start,_that.end);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( DateTime start,  DateTime end)  $default,) {final _that = this;
switch (_that) {
case _ObservationWindow():
return $default(_that.start,_that.end);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( DateTime start,  DateTime end)?  $default,) {final _that = this;
switch (_that) {
case _ObservationWindow() when $default != null:
return $default(_that.start,_that.end);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _ObservationWindow implements ObservationWindow {
  const _ObservationWindow({required this.start, required this.end});
  factory _ObservationWindow.fromJson(Map<String, dynamic> json) => _$ObservationWindowFromJson(json);

@override final  DateTime start;
@override final  DateTime end;

/// Create a copy of ObservationWindow
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$ObservationWindowCopyWith<_ObservationWindow> get copyWith => __$ObservationWindowCopyWithImpl<_ObservationWindow>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$ObservationWindowToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _ObservationWindow&&(identical(other.start, start) || other.start == start)&&(identical(other.end, end) || other.end == end));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,start,end);

@override
String toString() {
  return 'ObservationWindow(start: $start, end: $end)';
}


}

/// @nodoc
abstract mixin class _$ObservationWindowCopyWith<$Res> implements $ObservationWindowCopyWith<$Res> {
  factory _$ObservationWindowCopyWith(_ObservationWindow value, $Res Function(_ObservationWindow) _then) = __$ObservationWindowCopyWithImpl;
@override @useResult
$Res call({
 DateTime start, DateTime end
});




}
/// @nodoc
class __$ObservationWindowCopyWithImpl<$Res>
    implements _$ObservationWindowCopyWith<$Res> {
  __$ObservationWindowCopyWithImpl(this._self, this._then);

  final _ObservationWindow _self;
  final $Res Function(_ObservationWindow) _then;

/// Create a copy of ObservationWindow
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? start = null,Object? end = null,}) {
  return _then(_ObservationWindow(
start: null == start ? _self.start : start // ignore: cast_nullable_to_non_nullable
as DateTime,end: null == end ? _self.end : end // ignore: cast_nullable_to_non_nullable
as DateTime,
  ));
}


}


/// @nodoc
mixin _$ForecastReading {

 String get label; String? get value; String? get interpretation; String get impact;
/// Create a copy of ForecastReading
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ForecastReadingCopyWith<ForecastReading> get copyWith => _$ForecastReadingCopyWithImpl<ForecastReading>(this as ForecastReading, _$identity);

  /// Serializes this ForecastReading to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ForecastReading&&(identical(other.label, label) || other.label == label)&&(identical(other.value, value) || other.value == value)&&(identical(other.interpretation, interpretation) || other.interpretation == interpretation)&&(identical(other.impact, impact) || other.impact == impact));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,label,value,interpretation,impact);

@override
String toString() {
  return 'ForecastReading(label: $label, value: $value, interpretation: $interpretation, impact: $impact)';
}


}

/// @nodoc
abstract mixin class $ForecastReadingCopyWith<$Res>  {
  factory $ForecastReadingCopyWith(ForecastReading value, $Res Function(ForecastReading) _then) = _$ForecastReadingCopyWithImpl;
@useResult
$Res call({
 String label, String? value, String? interpretation, String impact
});




}
/// @nodoc
class _$ForecastReadingCopyWithImpl<$Res>
    implements $ForecastReadingCopyWith<$Res> {
  _$ForecastReadingCopyWithImpl(this._self, this._then);

  final ForecastReading _self;
  final $Res Function(ForecastReading) _then;

/// Create a copy of ForecastReading
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? label = null,Object? value = freezed,Object? interpretation = freezed,Object? impact = null,}) {
  return _then(_self.copyWith(
label: null == label ? _self.label : label // ignore: cast_nullable_to_non_nullable
as String,value: freezed == value ? _self.value : value // ignore: cast_nullable_to_non_nullable
as String?,interpretation: freezed == interpretation ? _self.interpretation : interpretation // ignore: cast_nullable_to_non_nullable
as String?,impact: null == impact ? _self.impact : impact // ignore: cast_nullable_to_non_nullable
as String,
  ));
}

}


/// Adds pattern-matching-related methods to [ForecastReading].
extension ForecastReadingPatterns on ForecastReading {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _ForecastReading value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _ForecastReading() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _ForecastReading value)  $default,){
final _that = this;
switch (_that) {
case _ForecastReading():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _ForecastReading value)?  $default,){
final _that = this;
switch (_that) {
case _ForecastReading() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String label,  String? value,  String? interpretation,  String impact)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _ForecastReading() when $default != null:
return $default(_that.label,_that.value,_that.interpretation,_that.impact);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String label,  String? value,  String? interpretation,  String impact)  $default,) {final _that = this;
switch (_that) {
case _ForecastReading():
return $default(_that.label,_that.value,_that.interpretation,_that.impact);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String label,  String? value,  String? interpretation,  String impact)?  $default,) {final _that = this;
switch (_that) {
case _ForecastReading() when $default != null:
return $default(_that.label,_that.value,_that.interpretation,_that.impact);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _ForecastReading implements ForecastReading {
  const _ForecastReading({required this.label, this.value, this.interpretation, required this.impact});
  factory _ForecastReading.fromJson(Map<String, dynamic> json) => _$ForecastReadingFromJson(json);

@override final  String label;
@override final  String? value;
@override final  String? interpretation;
@override final  String impact;

/// Create a copy of ForecastReading
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$ForecastReadingCopyWith<_ForecastReading> get copyWith => __$ForecastReadingCopyWithImpl<_ForecastReading>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$ForecastReadingToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _ForecastReading&&(identical(other.label, label) || other.label == label)&&(identical(other.value, value) || other.value == value)&&(identical(other.interpretation, interpretation) || other.interpretation == interpretation)&&(identical(other.impact, impact) || other.impact == impact));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,label,value,interpretation,impact);

@override
String toString() {
  return 'ForecastReading(label: $label, value: $value, interpretation: $interpretation, impact: $impact)';
}


}

/// @nodoc
abstract mixin class _$ForecastReadingCopyWith<$Res> implements $ForecastReadingCopyWith<$Res> {
  factory _$ForecastReadingCopyWith(_ForecastReading value, $Res Function(_ForecastReading) _then) = __$ForecastReadingCopyWithImpl;
@override @useResult
$Res call({
 String label, String? value, String? interpretation, String impact
});




}
/// @nodoc
class __$ForecastReadingCopyWithImpl<$Res>
    implements _$ForecastReadingCopyWith<$Res> {
  __$ForecastReadingCopyWithImpl(this._self, this._then);

  final _ForecastReading _self;
  final $Res Function(_ForecastReading) _then;

/// Create a copy of ForecastReading
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? label = null,Object? value = freezed,Object? interpretation = freezed,Object? impact = null,}) {
  return _then(_ForecastReading(
label: null == label ? _self.label : label // ignore: cast_nullable_to_non_nullable
as String,value: freezed == value ? _self.value : value // ignore: cast_nullable_to_non_nullable
as String?,interpretation: freezed == interpretation ? _self.interpretation : interpretation // ignore: cast_nullable_to_non_nullable
as String?,impact: null == impact ? _self.impact : impact // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}


/// @nodoc
mixin _$HourlyConditions {

 DateTime get time; int? get cloudPercent; int? get suitability;
/// Create a copy of HourlyConditions
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$HourlyConditionsCopyWith<HourlyConditions> get copyWith => _$HourlyConditionsCopyWithImpl<HourlyConditions>(this as HourlyConditions, _$identity);

  /// Serializes this HourlyConditions to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is HourlyConditions&&(identical(other.time, time) || other.time == time)&&(identical(other.cloudPercent, cloudPercent) || other.cloudPercent == cloudPercent)&&(identical(other.suitability, suitability) || other.suitability == suitability));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,time,cloudPercent,suitability);

@override
String toString() {
  return 'HourlyConditions(time: $time, cloudPercent: $cloudPercent, suitability: $suitability)';
}


}

/// @nodoc
abstract mixin class $HourlyConditionsCopyWith<$Res>  {
  factory $HourlyConditionsCopyWith(HourlyConditions value, $Res Function(HourlyConditions) _then) = _$HourlyConditionsCopyWithImpl;
@useResult
$Res call({
 DateTime time, int? cloudPercent, int? suitability
});




}
/// @nodoc
class _$HourlyConditionsCopyWithImpl<$Res>
    implements $HourlyConditionsCopyWith<$Res> {
  _$HourlyConditionsCopyWithImpl(this._self, this._then);

  final HourlyConditions _self;
  final $Res Function(HourlyConditions) _then;

/// Create a copy of HourlyConditions
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? time = null,Object? cloudPercent = freezed,Object? suitability = freezed,}) {
  return _then(_self.copyWith(
time: null == time ? _self.time : time // ignore: cast_nullable_to_non_nullable
as DateTime,cloudPercent: freezed == cloudPercent ? _self.cloudPercent : cloudPercent // ignore: cast_nullable_to_non_nullable
as int?,suitability: freezed == suitability ? _self.suitability : suitability // ignore: cast_nullable_to_non_nullable
as int?,
  ));
}

}


/// Adds pattern-matching-related methods to [HourlyConditions].
extension HourlyConditionsPatterns on HourlyConditions {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _HourlyConditions value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _HourlyConditions() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _HourlyConditions value)  $default,){
final _that = this;
switch (_that) {
case _HourlyConditions():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _HourlyConditions value)?  $default,){
final _that = this;
switch (_that) {
case _HourlyConditions() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( DateTime time,  int? cloudPercent,  int? suitability)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _HourlyConditions() when $default != null:
return $default(_that.time,_that.cloudPercent,_that.suitability);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( DateTime time,  int? cloudPercent,  int? suitability)  $default,) {final _that = this;
switch (_that) {
case _HourlyConditions():
return $default(_that.time,_that.cloudPercent,_that.suitability);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( DateTime time,  int? cloudPercent,  int? suitability)?  $default,) {final _that = this;
switch (_that) {
case _HourlyConditions() when $default != null:
return $default(_that.time,_that.cloudPercent,_that.suitability);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _HourlyConditions implements HourlyConditions {
  const _HourlyConditions({required this.time, this.cloudPercent, this.suitability});
  factory _HourlyConditions.fromJson(Map<String, dynamic> json) => _$HourlyConditionsFromJson(json);

@override final  DateTime time;
@override final  int? cloudPercent;
@override final  int? suitability;

/// Create a copy of HourlyConditions
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$HourlyConditionsCopyWith<_HourlyConditions> get copyWith => __$HourlyConditionsCopyWithImpl<_HourlyConditions>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$HourlyConditionsToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _HourlyConditions&&(identical(other.time, time) || other.time == time)&&(identical(other.cloudPercent, cloudPercent) || other.cloudPercent == cloudPercent)&&(identical(other.suitability, suitability) || other.suitability == suitability));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,time,cloudPercent,suitability);

@override
String toString() {
  return 'HourlyConditions(time: $time, cloudPercent: $cloudPercent, suitability: $suitability)';
}


}

/// @nodoc
abstract mixin class _$HourlyConditionsCopyWith<$Res> implements $HourlyConditionsCopyWith<$Res> {
  factory _$HourlyConditionsCopyWith(_HourlyConditions value, $Res Function(_HourlyConditions) _then) = __$HourlyConditionsCopyWithImpl;
@override @useResult
$Res call({
 DateTime time, int? cloudPercent, int? suitability
});




}
/// @nodoc
class __$HourlyConditionsCopyWithImpl<$Res>
    implements _$HourlyConditionsCopyWith<$Res> {
  __$HourlyConditionsCopyWithImpl(this._self, this._then);

  final _HourlyConditions _self;
  final $Res Function(_HourlyConditions) _then;

/// Create a copy of HourlyConditions
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? time = null,Object? cloudPercent = freezed,Object? suitability = freezed,}) {
  return _then(_HourlyConditions(
time: null == time ? _self.time : time // ignore: cast_nullable_to_non_nullable
as DateTime,cloudPercent: freezed == cloudPercent ? _self.cloudPercent : cloudPercent // ignore: cast_nullable_to_non_nullable
as int?,suitability: freezed == suitability ? _self.suitability : suitability // ignore: cast_nullable_to_non_nullable
as int?,
  ));
}


}


/// @nodoc
mixin _$ObservationForecast {

 Coordinates get point; DataSource get source; DateTime? get issuedAt; String? get provenance; String? get summary; String? get moonPhase; int? get overall; int? get atmosphere; ObservationWindow? get darkness; ObservationWindow? get recommended; List<ForecastReading> get readings; List<HourlyConditions> get hours;
/// Create a copy of ObservationForecast
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ObservationForecastCopyWith<ObservationForecast> get copyWith => _$ObservationForecastCopyWithImpl<ObservationForecast>(this as ObservationForecast, _$identity);

  /// Serializes this ObservationForecast to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ObservationForecast&&(identical(other.point, point) || other.point == point)&&(identical(other.source, source) || other.source == source)&&(identical(other.issuedAt, issuedAt) || other.issuedAt == issuedAt)&&(identical(other.provenance, provenance) || other.provenance == provenance)&&(identical(other.summary, summary) || other.summary == summary)&&(identical(other.moonPhase, moonPhase) || other.moonPhase == moonPhase)&&(identical(other.overall, overall) || other.overall == overall)&&(identical(other.atmosphere, atmosphere) || other.atmosphere == atmosphere)&&(identical(other.darkness, darkness) || other.darkness == darkness)&&(identical(other.recommended, recommended) || other.recommended == recommended)&&const DeepCollectionEquality().equals(other.readings, readings)&&const DeepCollectionEquality().equals(other.hours, hours));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,point,source,issuedAt,provenance,summary,moonPhase,overall,atmosphere,darkness,recommended,const DeepCollectionEquality().hash(readings),const DeepCollectionEquality().hash(hours));

@override
String toString() {
  return 'ObservationForecast(point: $point, source: $source, issuedAt: $issuedAt, provenance: $provenance, summary: $summary, moonPhase: $moonPhase, overall: $overall, atmosphere: $atmosphere, darkness: $darkness, recommended: $recommended, readings: $readings, hours: $hours)';
}


}

/// @nodoc
abstract mixin class $ObservationForecastCopyWith<$Res>  {
  factory $ObservationForecastCopyWith(ObservationForecast value, $Res Function(ObservationForecast) _then) = _$ObservationForecastCopyWithImpl;
@useResult
$Res call({
 Coordinates point, DataSource source, DateTime? issuedAt, String? provenance, String? summary, String? moonPhase, int? overall, int? atmosphere, ObservationWindow? darkness, ObservationWindow? recommended, List<ForecastReading> readings, List<HourlyConditions> hours
});


$CoordinatesCopyWith<$Res> get point;$ObservationWindowCopyWith<$Res>? get darkness;$ObservationWindowCopyWith<$Res>? get recommended;

}
/// @nodoc
class _$ObservationForecastCopyWithImpl<$Res>
    implements $ObservationForecastCopyWith<$Res> {
  _$ObservationForecastCopyWithImpl(this._self, this._then);

  final ObservationForecast _self;
  final $Res Function(ObservationForecast) _then;

/// Create a copy of ObservationForecast
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? point = null,Object? source = null,Object? issuedAt = freezed,Object? provenance = freezed,Object? summary = freezed,Object? moonPhase = freezed,Object? overall = freezed,Object? atmosphere = freezed,Object? darkness = freezed,Object? recommended = freezed,Object? readings = null,Object? hours = null,}) {
  return _then(_self.copyWith(
point: null == point ? _self.point : point // ignore: cast_nullable_to_non_nullable
as Coordinates,source: null == source ? _self.source : source // ignore: cast_nullable_to_non_nullable
as DataSource,issuedAt: freezed == issuedAt ? _self.issuedAt : issuedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,provenance: freezed == provenance ? _self.provenance : provenance // ignore: cast_nullable_to_non_nullable
as String?,summary: freezed == summary ? _self.summary : summary // ignore: cast_nullable_to_non_nullable
as String?,moonPhase: freezed == moonPhase ? _self.moonPhase : moonPhase // ignore: cast_nullable_to_non_nullable
as String?,overall: freezed == overall ? _self.overall : overall // ignore: cast_nullable_to_non_nullable
as int?,atmosphere: freezed == atmosphere ? _self.atmosphere : atmosphere // ignore: cast_nullable_to_non_nullable
as int?,darkness: freezed == darkness ? _self.darkness : darkness // ignore: cast_nullable_to_non_nullable
as ObservationWindow?,recommended: freezed == recommended ? _self.recommended : recommended // ignore: cast_nullable_to_non_nullable
as ObservationWindow?,readings: null == readings ? _self.readings : readings // ignore: cast_nullable_to_non_nullable
as List<ForecastReading>,hours: null == hours ? _self.hours : hours // ignore: cast_nullable_to_non_nullable
as List<HourlyConditions>,
  ));
}
/// Create a copy of ObservationForecast
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$CoordinatesCopyWith<$Res> get point {

  return $CoordinatesCopyWith<$Res>(_self.point, (value) {
    return _then(_self.copyWith(point: value));
  });
}/// Create a copy of ObservationForecast
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$ObservationWindowCopyWith<$Res>? get darkness {
    if (_self.darkness == null) {
    return null;
  }

  return $ObservationWindowCopyWith<$Res>(_self.darkness!, (value) {
    return _then(_self.copyWith(darkness: value));
  });
}/// Create a copy of ObservationForecast
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$ObservationWindowCopyWith<$Res>? get recommended {
    if (_self.recommended == null) {
    return null;
  }

  return $ObservationWindowCopyWith<$Res>(_self.recommended!, (value) {
    return _then(_self.copyWith(recommended: value));
  });
}
}


/// Adds pattern-matching-related methods to [ObservationForecast].
extension ObservationForecastPatterns on ObservationForecast {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _ObservationForecast value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _ObservationForecast() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _ObservationForecast value)  $default,){
final _that = this;
switch (_that) {
case _ObservationForecast():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _ObservationForecast value)?  $default,){
final _that = this;
switch (_that) {
case _ObservationForecast() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( Coordinates point,  DataSource source,  DateTime? issuedAt,  String? provenance,  String? summary,  String? moonPhase,  int? overall,  int? atmosphere,  ObservationWindow? darkness,  ObservationWindow? recommended,  List<ForecastReading> readings,  List<HourlyConditions> hours)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _ObservationForecast() when $default != null:
return $default(_that.point,_that.source,_that.issuedAt,_that.provenance,_that.summary,_that.moonPhase,_that.overall,_that.atmosphere,_that.darkness,_that.recommended,_that.readings,_that.hours);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( Coordinates point,  DataSource source,  DateTime? issuedAt,  String? provenance,  String? summary,  String? moonPhase,  int? overall,  int? atmosphere,  ObservationWindow? darkness,  ObservationWindow? recommended,  List<ForecastReading> readings,  List<HourlyConditions> hours)  $default,) {final _that = this;
switch (_that) {
case _ObservationForecast():
return $default(_that.point,_that.source,_that.issuedAt,_that.provenance,_that.summary,_that.moonPhase,_that.overall,_that.atmosphere,_that.darkness,_that.recommended,_that.readings,_that.hours);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( Coordinates point,  DataSource source,  DateTime? issuedAt,  String? provenance,  String? summary,  String? moonPhase,  int? overall,  int? atmosphere,  ObservationWindow? darkness,  ObservationWindow? recommended,  List<ForecastReading> readings,  List<HourlyConditions> hours)?  $default,) {final _that = this;
switch (_that) {
case _ObservationForecast() when $default != null:
return $default(_that.point,_that.source,_that.issuedAt,_that.provenance,_that.summary,_that.moonPhase,_that.overall,_that.atmosphere,_that.darkness,_that.recommended,_that.readings,_that.hours);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _ObservationForecast implements ObservationForecast {
  const _ObservationForecast({required this.point, required this.source, this.issuedAt, this.provenance, this.summary, this.moonPhase, this.overall, this.atmosphere, this.darkness, this.recommended, final  List<ForecastReading> readings = const [], final  List<HourlyConditions> hours = const []}): _readings = readings,_hours = hours;
  factory _ObservationForecast.fromJson(Map<String, dynamic> json) => _$ObservationForecastFromJson(json);

@override final  Coordinates point;
@override final  DataSource source;
@override final  DateTime? issuedAt;
@override final  String? provenance;
@override final  String? summary;
@override final  String? moonPhase;
@override final  int? overall;
@override final  int? atmosphere;
@override final  ObservationWindow? darkness;
@override final  ObservationWindow? recommended;
 final  List<ForecastReading> _readings;
@override@JsonKey() List<ForecastReading> get readings {
  if (_readings is EqualUnmodifiableListView) return _readings;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_readings);
}

 final  List<HourlyConditions> _hours;
@override@JsonKey() List<HourlyConditions> get hours {
  if (_hours is EqualUnmodifiableListView) return _hours;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_hours);
}


/// Create a copy of ObservationForecast
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$ObservationForecastCopyWith<_ObservationForecast> get copyWith => __$ObservationForecastCopyWithImpl<_ObservationForecast>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$ObservationForecastToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _ObservationForecast&&(identical(other.point, point) || other.point == point)&&(identical(other.source, source) || other.source == source)&&(identical(other.issuedAt, issuedAt) || other.issuedAt == issuedAt)&&(identical(other.provenance, provenance) || other.provenance == provenance)&&(identical(other.summary, summary) || other.summary == summary)&&(identical(other.moonPhase, moonPhase) || other.moonPhase == moonPhase)&&(identical(other.overall, overall) || other.overall == overall)&&(identical(other.atmosphere, atmosphere) || other.atmosphere == atmosphere)&&(identical(other.darkness, darkness) || other.darkness == darkness)&&(identical(other.recommended, recommended) || other.recommended == recommended)&&const DeepCollectionEquality().equals(other._readings, _readings)&&const DeepCollectionEquality().equals(other._hours, _hours));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,point,source,issuedAt,provenance,summary,moonPhase,overall,atmosphere,darkness,recommended,const DeepCollectionEquality().hash(_readings),const DeepCollectionEquality().hash(_hours));

@override
String toString() {
  return 'ObservationForecast(point: $point, source: $source, issuedAt: $issuedAt, provenance: $provenance, summary: $summary, moonPhase: $moonPhase, overall: $overall, atmosphere: $atmosphere, darkness: $darkness, recommended: $recommended, readings: $readings, hours: $hours)';
}


}

/// @nodoc
abstract mixin class _$ObservationForecastCopyWith<$Res> implements $ObservationForecastCopyWith<$Res> {
  factory _$ObservationForecastCopyWith(_ObservationForecast value, $Res Function(_ObservationForecast) _then) = __$ObservationForecastCopyWithImpl;
@override @useResult
$Res call({
 Coordinates point, DataSource source, DateTime? issuedAt, String? provenance, String? summary, String? moonPhase, int? overall, int? atmosphere, ObservationWindow? darkness, ObservationWindow? recommended, List<ForecastReading> readings, List<HourlyConditions> hours
});


@override $CoordinatesCopyWith<$Res> get point;@override $ObservationWindowCopyWith<$Res>? get darkness;@override $ObservationWindowCopyWith<$Res>? get recommended;

}
/// @nodoc
class __$ObservationForecastCopyWithImpl<$Res>
    implements _$ObservationForecastCopyWith<$Res> {
  __$ObservationForecastCopyWithImpl(this._self, this._then);

  final _ObservationForecast _self;
  final $Res Function(_ObservationForecast) _then;

/// Create a copy of ObservationForecast
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? point = null,Object? source = null,Object? issuedAt = freezed,Object? provenance = freezed,Object? summary = freezed,Object? moonPhase = freezed,Object? overall = freezed,Object? atmosphere = freezed,Object? darkness = freezed,Object? recommended = freezed,Object? readings = null,Object? hours = null,}) {
  return _then(_ObservationForecast(
point: null == point ? _self.point : point // ignore: cast_nullable_to_non_nullable
as Coordinates,source: null == source ? _self.source : source // ignore: cast_nullable_to_non_nullable
as DataSource,issuedAt: freezed == issuedAt ? _self.issuedAt : issuedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,provenance: freezed == provenance ? _self.provenance : provenance // ignore: cast_nullable_to_non_nullable
as String?,summary: freezed == summary ? _self.summary : summary // ignore: cast_nullable_to_non_nullable
as String?,moonPhase: freezed == moonPhase ? _self.moonPhase : moonPhase // ignore: cast_nullable_to_non_nullable
as String?,overall: freezed == overall ? _self.overall : overall // ignore: cast_nullable_to_non_nullable
as int?,atmosphere: freezed == atmosphere ? _self.atmosphere : atmosphere // ignore: cast_nullable_to_non_nullable
as int?,darkness: freezed == darkness ? _self.darkness : darkness // ignore: cast_nullable_to_non_nullable
as ObservationWindow?,recommended: freezed == recommended ? _self.recommended : recommended // ignore: cast_nullable_to_non_nullable
as ObservationWindow?,readings: null == readings ? _self._readings : readings // ignore: cast_nullable_to_non_nullable
as List<ForecastReading>,hours: null == hours ? _self._hours : hours // ignore: cast_nullable_to_non_nullable
as List<HourlyConditions>,
  ));
}

/// Create a copy of ObservationForecast
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$CoordinatesCopyWith<$Res> get point {

  return $CoordinatesCopyWith<$Res>(_self.point, (value) {
    return _then(_self.copyWith(point: value));
  });
}/// Create a copy of ObservationForecast
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$ObservationWindowCopyWith<$Res>? get darkness {
    if (_self.darkness == null) {
    return null;
  }

  return $ObservationWindowCopyWith<$Res>(_self.darkness!, (value) {
    return _then(_self.copyWith(darkness: value));
  });
}/// Create a copy of ObservationForecast
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$ObservationWindowCopyWith<$Res>? get recommended {
    if (_self.recommended == null) {
    return null;
  }

  return $ObservationWindowCopyWith<$Res>(_self.recommended!, (value) {
    return _then(_self.copyWith(recommended: value));
  });
}
}


/// @nodoc
mixin _$SuitabilityFactor {

 String get label; int? get score; String get evidence;
/// Create a copy of SuitabilityFactor
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SuitabilityFactorCopyWith<SuitabilityFactor> get copyWith => _$SuitabilityFactorCopyWithImpl<SuitabilityFactor>(this as SuitabilityFactor, _$identity);

  /// Serializes this SuitabilityFactor to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is SuitabilityFactor&&(identical(other.label, label) || other.label == label)&&(identical(other.score, score) || other.score == score)&&(identical(other.evidence, evidence) || other.evidence == evidence));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,label,score,evidence);

@override
String toString() {
  return 'SuitabilityFactor(label: $label, score: $score, evidence: $evidence)';
}


}

/// @nodoc
abstract mixin class $SuitabilityFactorCopyWith<$Res>  {
  factory $SuitabilityFactorCopyWith(SuitabilityFactor value, $Res Function(SuitabilityFactor) _then) = _$SuitabilityFactorCopyWithImpl;
@useResult
$Res call({
 String label, int? score, String evidence
});




}
/// @nodoc
class _$SuitabilityFactorCopyWithImpl<$Res>
    implements $SuitabilityFactorCopyWith<$Res> {
  _$SuitabilityFactorCopyWithImpl(this._self, this._then);

  final SuitabilityFactor _self;
  final $Res Function(SuitabilityFactor) _then;

/// Create a copy of SuitabilityFactor
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? label = null,Object? score = freezed,Object? evidence = null,}) {
  return _then(_self.copyWith(
label: null == label ? _self.label : label // ignore: cast_nullable_to_non_nullable
as String,score: freezed == score ? _self.score : score // ignore: cast_nullable_to_non_nullable
as int?,evidence: null == evidence ? _self.evidence : evidence // ignore: cast_nullable_to_non_nullable
as String,
  ));
}

}


/// Adds pattern-matching-related methods to [SuitabilityFactor].
extension SuitabilityFactorPatterns on SuitabilityFactor {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _SuitabilityFactor value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _SuitabilityFactor() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _SuitabilityFactor value)  $default,){
final _that = this;
switch (_that) {
case _SuitabilityFactor():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _SuitabilityFactor value)?  $default,){
final _that = this;
switch (_that) {
case _SuitabilityFactor() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String label,  int? score,  String evidence)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _SuitabilityFactor() when $default != null:
return $default(_that.label,_that.score,_that.evidence);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String label,  int? score,  String evidence)  $default,) {final _that = this;
switch (_that) {
case _SuitabilityFactor():
return $default(_that.label,_that.score,_that.evidence);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String label,  int? score,  String evidence)?  $default,) {final _that = this;
switch (_that) {
case _SuitabilityFactor() when $default != null:
return $default(_that.label,_that.score,_that.evidence);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _SuitabilityFactor implements SuitabilityFactor {
  const _SuitabilityFactor({required this.label, this.score, required this.evidence});
  factory _SuitabilityFactor.fromJson(Map<String, dynamic> json) => _$SuitabilityFactorFromJson(json);

@override final  String label;
@override final  int? score;
@override final  String evidence;

/// Create a copy of SuitabilityFactor
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$SuitabilityFactorCopyWith<_SuitabilityFactor> get copyWith => __$SuitabilityFactorCopyWithImpl<_SuitabilityFactor>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$SuitabilityFactorToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _SuitabilityFactor&&(identical(other.label, label) || other.label == label)&&(identical(other.score, score) || other.score == score)&&(identical(other.evidence, evidence) || other.evidence == evidence));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,label,score,evidence);

@override
String toString() {
  return 'SuitabilityFactor(label: $label, score: $score, evidence: $evidence)';
}


}

/// @nodoc
abstract mixin class _$SuitabilityFactorCopyWith<$Res> implements $SuitabilityFactorCopyWith<$Res> {
  factory _$SuitabilityFactorCopyWith(_SuitabilityFactor value, $Res Function(_SuitabilityFactor) _then) = __$SuitabilityFactorCopyWithImpl;
@override @useResult
$Res call({
 String label, int? score, String evidence
});




}
/// @nodoc
class __$SuitabilityFactorCopyWithImpl<$Res>
    implements _$SuitabilityFactorCopyWith<$Res> {
  __$SuitabilityFactorCopyWithImpl(this._self, this._then);

  final _SuitabilityFactor _self;
  final $Res Function(_SuitabilityFactor) _then;

/// Create a copy of SuitabilityFactor
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? label = null,Object? score = freezed,Object? evidence = null,}) {
  return _then(_SuitabilityFactor(
label: null == label ? _self.label : label // ignore: cast_nullable_to_non_nullable
as String,score: freezed == score ? _self.score : score // ignore: cast_nullable_to_non_nullable
as int?,evidence: null == evidence ? _self.evidence : evidence // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}


/// @nodoc
mixin _$SuitabilityAssessment {

 AssessmentStatus get status; String get summary; DataSource get source; int? get overall; List<SuitabilityFactor> get factors; List<HourlyConditions> get hours; List<String> get affectedTargetIds; List<String> get alternatives; ObservationWindow? get affectedWindow; bool get canUseSchedule;
/// Create a copy of SuitabilityAssessment
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SuitabilityAssessmentCopyWith<SuitabilityAssessment> get copyWith => _$SuitabilityAssessmentCopyWithImpl<SuitabilityAssessment>(this as SuitabilityAssessment, _$identity);

  /// Serializes this SuitabilityAssessment to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is SuitabilityAssessment&&(identical(other.status, status) || other.status == status)&&(identical(other.summary, summary) || other.summary == summary)&&(identical(other.source, source) || other.source == source)&&(identical(other.overall, overall) || other.overall == overall)&&const DeepCollectionEquality().equals(other.factors, factors)&&const DeepCollectionEquality().equals(other.hours, hours)&&const DeepCollectionEquality().equals(other.affectedTargetIds, affectedTargetIds)&&const DeepCollectionEquality().equals(other.alternatives, alternatives)&&(identical(other.affectedWindow, affectedWindow) || other.affectedWindow == affectedWindow)&&(identical(other.canUseSchedule, canUseSchedule) || other.canUseSchedule == canUseSchedule));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,status,summary,source,overall,const DeepCollectionEquality().hash(factors),const DeepCollectionEquality().hash(hours),const DeepCollectionEquality().hash(affectedTargetIds),const DeepCollectionEquality().hash(alternatives),affectedWindow,canUseSchedule);

@override
String toString() {
  return 'SuitabilityAssessment(status: $status, summary: $summary, source: $source, overall: $overall, factors: $factors, hours: $hours, affectedTargetIds: $affectedTargetIds, alternatives: $alternatives, affectedWindow: $affectedWindow, canUseSchedule: $canUseSchedule)';
}


}

/// @nodoc
abstract mixin class $SuitabilityAssessmentCopyWith<$Res>  {
  factory $SuitabilityAssessmentCopyWith(SuitabilityAssessment value, $Res Function(SuitabilityAssessment) _then) = _$SuitabilityAssessmentCopyWithImpl;
@useResult
$Res call({
 AssessmentStatus status, String summary, DataSource source, int? overall, List<SuitabilityFactor> factors, List<HourlyConditions> hours, List<String> affectedTargetIds, List<String> alternatives, ObservationWindow? affectedWindow, bool canUseSchedule
});


$ObservationWindowCopyWith<$Res>? get affectedWindow;

}
/// @nodoc
class _$SuitabilityAssessmentCopyWithImpl<$Res>
    implements $SuitabilityAssessmentCopyWith<$Res> {
  _$SuitabilityAssessmentCopyWithImpl(this._self, this._then);

  final SuitabilityAssessment _self;
  final $Res Function(SuitabilityAssessment) _then;

/// Create a copy of SuitabilityAssessment
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? status = null,Object? summary = null,Object? source = null,Object? overall = freezed,Object? factors = null,Object? hours = null,Object? affectedTargetIds = null,Object? alternatives = null,Object? affectedWindow = freezed,Object? canUseSchedule = null,}) {
  return _then(_self.copyWith(
status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as AssessmentStatus,summary: null == summary ? _self.summary : summary // ignore: cast_nullable_to_non_nullable
as String,source: null == source ? _self.source : source // ignore: cast_nullable_to_non_nullable
as DataSource,overall: freezed == overall ? _self.overall : overall // ignore: cast_nullable_to_non_nullable
as int?,factors: null == factors ? _self.factors : factors // ignore: cast_nullable_to_non_nullable
as List<SuitabilityFactor>,hours: null == hours ? _self.hours : hours // ignore: cast_nullable_to_non_nullable
as List<HourlyConditions>,affectedTargetIds: null == affectedTargetIds ? _self.affectedTargetIds : affectedTargetIds // ignore: cast_nullable_to_non_nullable
as List<String>,alternatives: null == alternatives ? _self.alternatives : alternatives // ignore: cast_nullable_to_non_nullable
as List<String>,affectedWindow: freezed == affectedWindow ? _self.affectedWindow : affectedWindow // ignore: cast_nullable_to_non_nullable
as ObservationWindow?,canUseSchedule: null == canUseSchedule ? _self.canUseSchedule : canUseSchedule // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}
/// Create a copy of SuitabilityAssessment
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$ObservationWindowCopyWith<$Res>? get affectedWindow {
    if (_self.affectedWindow == null) {
    return null;
  }

  return $ObservationWindowCopyWith<$Res>(_self.affectedWindow!, (value) {
    return _then(_self.copyWith(affectedWindow: value));
  });
}
}


/// Adds pattern-matching-related methods to [SuitabilityAssessment].
extension SuitabilityAssessmentPatterns on SuitabilityAssessment {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _SuitabilityAssessment value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _SuitabilityAssessment() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _SuitabilityAssessment value)  $default,){
final _that = this;
switch (_that) {
case _SuitabilityAssessment():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _SuitabilityAssessment value)?  $default,){
final _that = this;
switch (_that) {
case _SuitabilityAssessment() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( AssessmentStatus status,  String summary,  DataSource source,  int? overall,  List<SuitabilityFactor> factors,  List<HourlyConditions> hours,  List<String> affectedTargetIds,  List<String> alternatives,  ObservationWindow? affectedWindow,  bool canUseSchedule)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _SuitabilityAssessment() when $default != null:
return $default(_that.status,_that.summary,_that.source,_that.overall,_that.factors,_that.hours,_that.affectedTargetIds,_that.alternatives,_that.affectedWindow,_that.canUseSchedule);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( AssessmentStatus status,  String summary,  DataSource source,  int? overall,  List<SuitabilityFactor> factors,  List<HourlyConditions> hours,  List<String> affectedTargetIds,  List<String> alternatives,  ObservationWindow? affectedWindow,  bool canUseSchedule)  $default,) {final _that = this;
switch (_that) {
case _SuitabilityAssessment():
return $default(_that.status,_that.summary,_that.source,_that.overall,_that.factors,_that.hours,_that.affectedTargetIds,_that.alternatives,_that.affectedWindow,_that.canUseSchedule);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( AssessmentStatus status,  String summary,  DataSource source,  int? overall,  List<SuitabilityFactor> factors,  List<HourlyConditions> hours,  List<String> affectedTargetIds,  List<String> alternatives,  ObservationWindow? affectedWindow,  bool canUseSchedule)?  $default,) {final _that = this;
switch (_that) {
case _SuitabilityAssessment() when $default != null:
return $default(_that.status,_that.summary,_that.source,_that.overall,_that.factors,_that.hours,_that.affectedTargetIds,_that.alternatives,_that.affectedWindow,_that.canUseSchedule);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _SuitabilityAssessment implements SuitabilityAssessment {
  const _SuitabilityAssessment({required this.status, required this.summary, this.source = DataSource.demo, this.overall, final  List<SuitabilityFactor> factors = const [], final  List<HourlyConditions> hours = const [], final  List<String> affectedTargetIds = const [], final  List<String> alternatives = const [], this.affectedWindow, this.canUseSchedule = true}): _factors = factors,_hours = hours,_affectedTargetIds = affectedTargetIds,_alternatives = alternatives;
  factory _SuitabilityAssessment.fromJson(Map<String, dynamic> json) => _$SuitabilityAssessmentFromJson(json);

@override final  AssessmentStatus status;
@override final  String summary;
@override@JsonKey() final  DataSource source;
@override final  int? overall;
 final  List<SuitabilityFactor> _factors;
@override@JsonKey() List<SuitabilityFactor> get factors {
  if (_factors is EqualUnmodifiableListView) return _factors;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_factors);
}

 final  List<HourlyConditions> _hours;
@override@JsonKey() List<HourlyConditions> get hours {
  if (_hours is EqualUnmodifiableListView) return _hours;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_hours);
}

 final  List<String> _affectedTargetIds;
@override@JsonKey() List<String> get affectedTargetIds {
  if (_affectedTargetIds is EqualUnmodifiableListView) return _affectedTargetIds;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_affectedTargetIds);
}

 final  List<String> _alternatives;
@override@JsonKey() List<String> get alternatives {
  if (_alternatives is EqualUnmodifiableListView) return _alternatives;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_alternatives);
}

@override final  ObservationWindow? affectedWindow;
@override@JsonKey() final  bool canUseSchedule;

/// Create a copy of SuitabilityAssessment
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$SuitabilityAssessmentCopyWith<_SuitabilityAssessment> get copyWith => __$SuitabilityAssessmentCopyWithImpl<_SuitabilityAssessment>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$SuitabilityAssessmentToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _SuitabilityAssessment&&(identical(other.status, status) || other.status == status)&&(identical(other.summary, summary) || other.summary == summary)&&(identical(other.source, source) || other.source == source)&&(identical(other.overall, overall) || other.overall == overall)&&const DeepCollectionEquality().equals(other._factors, _factors)&&const DeepCollectionEquality().equals(other._hours, _hours)&&const DeepCollectionEquality().equals(other._affectedTargetIds, _affectedTargetIds)&&const DeepCollectionEquality().equals(other._alternatives, _alternatives)&&(identical(other.affectedWindow, affectedWindow) || other.affectedWindow == affectedWindow)&&(identical(other.canUseSchedule, canUseSchedule) || other.canUseSchedule == canUseSchedule));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,status,summary,source,overall,const DeepCollectionEquality().hash(_factors),const DeepCollectionEquality().hash(_hours),const DeepCollectionEquality().hash(_affectedTargetIds),const DeepCollectionEquality().hash(_alternatives),affectedWindow,canUseSchedule);

@override
String toString() {
  return 'SuitabilityAssessment(status: $status, summary: $summary, source: $source, overall: $overall, factors: $factors, hours: $hours, affectedTargetIds: $affectedTargetIds, alternatives: $alternatives, affectedWindow: $affectedWindow, canUseSchedule: $canUseSchedule)';
}


}

/// @nodoc
abstract mixin class _$SuitabilityAssessmentCopyWith<$Res> implements $SuitabilityAssessmentCopyWith<$Res> {
  factory _$SuitabilityAssessmentCopyWith(_SuitabilityAssessment value, $Res Function(_SuitabilityAssessment) _then) = __$SuitabilityAssessmentCopyWithImpl;
@override @useResult
$Res call({
 AssessmentStatus status, String summary, DataSource source, int? overall, List<SuitabilityFactor> factors, List<HourlyConditions> hours, List<String> affectedTargetIds, List<String> alternatives, ObservationWindow? affectedWindow, bool canUseSchedule
});


@override $ObservationWindowCopyWith<$Res>? get affectedWindow;

}
/// @nodoc
class __$SuitabilityAssessmentCopyWithImpl<$Res>
    implements _$SuitabilityAssessmentCopyWith<$Res> {
  __$SuitabilityAssessmentCopyWithImpl(this._self, this._then);

  final _SuitabilityAssessment _self;
  final $Res Function(_SuitabilityAssessment) _then;

/// Create a copy of SuitabilityAssessment
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? status = null,Object? summary = null,Object? source = null,Object? overall = freezed,Object? factors = null,Object? hours = null,Object? affectedTargetIds = null,Object? alternatives = null,Object? affectedWindow = freezed,Object? canUseSchedule = null,}) {
  return _then(_SuitabilityAssessment(
status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as AssessmentStatus,summary: null == summary ? _self.summary : summary // ignore: cast_nullable_to_non_nullable
as String,source: null == source ? _self.source : source // ignore: cast_nullable_to_non_nullable
as DataSource,overall: freezed == overall ? _self.overall : overall // ignore: cast_nullable_to_non_nullable
as int?,factors: null == factors ? _self._factors : factors // ignore: cast_nullable_to_non_nullable
as List<SuitabilityFactor>,hours: null == hours ? _self._hours : hours // ignore: cast_nullable_to_non_nullable
as List<HourlyConditions>,affectedTargetIds: null == affectedTargetIds ? _self._affectedTargetIds : affectedTargetIds // ignore: cast_nullable_to_non_nullable
as List<String>,alternatives: null == alternatives ? _self._alternatives : alternatives // ignore: cast_nullable_to_non_nullable
as List<String>,affectedWindow: freezed == affectedWindow ? _self.affectedWindow : affectedWindow // ignore: cast_nullable_to_non_nullable
as ObservationWindow?,canUseSchedule: null == canUseSchedule ? _self.canUseSchedule : canUseSchedule // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}

/// Create a copy of SuitabilityAssessment
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$ObservationWindowCopyWith<$Res>? get affectedWindow {
    if (_self.affectedWindow == null) {
    return null;
  }

  return $ObservationWindowCopyWith<$Res>(_self.affectedWindow!, (value) {
    return _then(_self.copyWith(affectedWindow: value));
  });
}
}


/// @nodoc
mixin _$EquipmentCatalogEntry {

 String get id; String get maker; String get model; EquipmentKind get kind; Map<String, String> get specifications; String get manufacturerUrl;
/// Create a copy of EquipmentCatalogEntry
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$EquipmentCatalogEntryCopyWith<EquipmentCatalogEntry> get copyWith => _$EquipmentCatalogEntryCopyWithImpl<EquipmentCatalogEntry>(this as EquipmentCatalogEntry, _$identity);

  /// Serializes this EquipmentCatalogEntry to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is EquipmentCatalogEntry&&(identical(other.id, id) || other.id == id)&&(identical(other.maker, maker) || other.maker == maker)&&(identical(other.model, model) || other.model == model)&&(identical(other.kind, kind) || other.kind == kind)&&const DeepCollectionEquality().equals(other.specifications, specifications)&&(identical(other.manufacturerUrl, manufacturerUrl) || other.manufacturerUrl == manufacturerUrl));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,maker,model,kind,const DeepCollectionEquality().hash(specifications),manufacturerUrl);

@override
String toString() {
  return 'EquipmentCatalogEntry(id: $id, maker: $maker, model: $model, kind: $kind, specifications: $specifications, manufacturerUrl: $manufacturerUrl)';
}


}

/// @nodoc
abstract mixin class $EquipmentCatalogEntryCopyWith<$Res>  {
  factory $EquipmentCatalogEntryCopyWith(EquipmentCatalogEntry value, $Res Function(EquipmentCatalogEntry) _then) = _$EquipmentCatalogEntryCopyWithImpl;
@useResult
$Res call({
 String id, String maker, String model, EquipmentKind kind, Map<String, String> specifications, String manufacturerUrl
});




}
/// @nodoc
class _$EquipmentCatalogEntryCopyWithImpl<$Res>
    implements $EquipmentCatalogEntryCopyWith<$Res> {
  _$EquipmentCatalogEntryCopyWithImpl(this._self, this._then);

  final EquipmentCatalogEntry _self;
  final $Res Function(EquipmentCatalogEntry) _then;

/// Create a copy of EquipmentCatalogEntry
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? maker = null,Object? model = null,Object? kind = null,Object? specifications = null,Object? manufacturerUrl = null,}) {
  return _then(_self.copyWith(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,maker: null == maker ? _self.maker : maker // ignore: cast_nullable_to_non_nullable
as String,model: null == model ? _self.model : model // ignore: cast_nullable_to_non_nullable
as String,kind: null == kind ? _self.kind : kind // ignore: cast_nullable_to_non_nullable
as EquipmentKind,specifications: null == specifications ? _self.specifications : specifications // ignore: cast_nullable_to_non_nullable
as Map<String, String>,manufacturerUrl: null == manufacturerUrl ? _self.manufacturerUrl : manufacturerUrl // ignore: cast_nullable_to_non_nullable
as String,
  ));
}

}


/// Adds pattern-matching-related methods to [EquipmentCatalogEntry].
extension EquipmentCatalogEntryPatterns on EquipmentCatalogEntry {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _EquipmentCatalogEntry value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _EquipmentCatalogEntry() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _EquipmentCatalogEntry value)  $default,){
final _that = this;
switch (_that) {
case _EquipmentCatalogEntry():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _EquipmentCatalogEntry value)?  $default,){
final _that = this;
switch (_that) {
case _EquipmentCatalogEntry() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String maker,  String model,  EquipmentKind kind,  Map<String, String> specifications,  String manufacturerUrl)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _EquipmentCatalogEntry() when $default != null:
return $default(_that.id,_that.maker,_that.model,_that.kind,_that.specifications,_that.manufacturerUrl);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String maker,  String model,  EquipmentKind kind,  Map<String, String> specifications,  String manufacturerUrl)  $default,) {final _that = this;
switch (_that) {
case _EquipmentCatalogEntry():
return $default(_that.id,_that.maker,_that.model,_that.kind,_that.specifications,_that.manufacturerUrl);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String maker,  String model,  EquipmentKind kind,  Map<String, String> specifications,  String manufacturerUrl)?  $default,) {final _that = this;
switch (_that) {
case _EquipmentCatalogEntry() when $default != null:
return $default(_that.id,_that.maker,_that.model,_that.kind,_that.specifications,_that.manufacturerUrl);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _EquipmentCatalogEntry implements EquipmentCatalogEntry {
  const _EquipmentCatalogEntry({required this.id, required this.maker, required this.model, required this.kind, required final  Map<String, String> specifications, required this.manufacturerUrl}): _specifications = specifications;
  factory _EquipmentCatalogEntry.fromJson(Map<String, dynamic> json) => _$EquipmentCatalogEntryFromJson(json);

@override final  String id;
@override final  String maker;
@override final  String model;
@override final  EquipmentKind kind;
 final  Map<String, String> _specifications;
@override Map<String, String> get specifications {
  if (_specifications is EqualUnmodifiableMapView) return _specifications;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableMapView(_specifications);
}

@override final  String manufacturerUrl;

/// Create a copy of EquipmentCatalogEntry
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$EquipmentCatalogEntryCopyWith<_EquipmentCatalogEntry> get copyWith => __$EquipmentCatalogEntryCopyWithImpl<_EquipmentCatalogEntry>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$EquipmentCatalogEntryToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _EquipmentCatalogEntry&&(identical(other.id, id) || other.id == id)&&(identical(other.maker, maker) || other.maker == maker)&&(identical(other.model, model) || other.model == model)&&(identical(other.kind, kind) || other.kind == kind)&&const DeepCollectionEquality().equals(other._specifications, _specifications)&&(identical(other.manufacturerUrl, manufacturerUrl) || other.manufacturerUrl == manufacturerUrl));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,maker,model,kind,const DeepCollectionEquality().hash(_specifications),manufacturerUrl);

@override
String toString() {
  return 'EquipmentCatalogEntry(id: $id, maker: $maker, model: $model, kind: $kind, specifications: $specifications, manufacturerUrl: $manufacturerUrl)';
}


}

/// @nodoc
abstract mixin class _$EquipmentCatalogEntryCopyWith<$Res> implements $EquipmentCatalogEntryCopyWith<$Res> {
  factory _$EquipmentCatalogEntryCopyWith(_EquipmentCatalogEntry value, $Res Function(_EquipmentCatalogEntry) _then) = __$EquipmentCatalogEntryCopyWithImpl;
@override @useResult
$Res call({
 String id, String maker, String model, EquipmentKind kind, Map<String, String> specifications, String manufacturerUrl
});




}
/// @nodoc
class __$EquipmentCatalogEntryCopyWithImpl<$Res>
    implements _$EquipmentCatalogEntryCopyWith<$Res> {
  __$EquipmentCatalogEntryCopyWithImpl(this._self, this._then);

  final _EquipmentCatalogEntry _self;
  final $Res Function(_EquipmentCatalogEntry) _then;

/// Create a copy of EquipmentCatalogEntry
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? maker = null,Object? model = null,Object? kind = null,Object? specifications = null,Object? manufacturerUrl = null,}) {
  return _then(_EquipmentCatalogEntry(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,maker: null == maker ? _self.maker : maker // ignore: cast_nullable_to_non_nullable
as String,model: null == model ? _self.model : model // ignore: cast_nullable_to_non_nullable
as String,kind: null == kind ? _self.kind : kind // ignore: cast_nullable_to_non_nullable
as EquipmentKind,specifications: null == specifications ? _self._specifications : specifications // ignore: cast_nullable_to_non_nullable
as Map<String, String>,manufacturerUrl: null == manufacturerUrl ? _self.manufacturerUrl : manufacturerUrl // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}


/// @nodoc
mixin _$TargetOutlook {

 String get targetId; int? get observability; ObservationWindow? get window;
/// Create a copy of TargetOutlook
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$TargetOutlookCopyWith<TargetOutlook> get copyWith => _$TargetOutlookCopyWithImpl<TargetOutlook>(this as TargetOutlook, _$identity);

  /// Serializes this TargetOutlook to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is TargetOutlook&&(identical(other.targetId, targetId) || other.targetId == targetId)&&(identical(other.observability, observability) || other.observability == observability)&&(identical(other.window, window) || other.window == window));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,targetId,observability,window);

@override
String toString() {
  return 'TargetOutlook(targetId: $targetId, observability: $observability, window: $window)';
}


}

/// @nodoc
abstract mixin class $TargetOutlookCopyWith<$Res>  {
  factory $TargetOutlookCopyWith(TargetOutlook value, $Res Function(TargetOutlook) _then) = _$TargetOutlookCopyWithImpl;
@useResult
$Res call({
 String targetId, int? observability, ObservationWindow? window
});


$ObservationWindowCopyWith<$Res>? get window;

}
/// @nodoc
class _$TargetOutlookCopyWithImpl<$Res>
    implements $TargetOutlookCopyWith<$Res> {
  _$TargetOutlookCopyWithImpl(this._self, this._then);

  final TargetOutlook _self;
  final $Res Function(TargetOutlook) _then;

/// Create a copy of TargetOutlook
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? targetId = null,Object? observability = freezed,Object? window = freezed,}) {
  return _then(_self.copyWith(
targetId: null == targetId ? _self.targetId : targetId // ignore: cast_nullable_to_non_nullable
as String,observability: freezed == observability ? _self.observability : observability // ignore: cast_nullable_to_non_nullable
as int?,window: freezed == window ? _self.window : window // ignore: cast_nullable_to_non_nullable
as ObservationWindow?,
  ));
}
/// Create a copy of TargetOutlook
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$ObservationWindowCopyWith<$Res>? get window {
    if (_self.window == null) {
    return null;
  }

  return $ObservationWindowCopyWith<$Res>(_self.window!, (value) {
    return _then(_self.copyWith(window: value));
  });
}
}


/// Adds pattern-matching-related methods to [TargetOutlook].
extension TargetOutlookPatterns on TargetOutlook {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _TargetOutlook value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _TargetOutlook() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _TargetOutlook value)  $default,){
final _that = this;
switch (_that) {
case _TargetOutlook():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _TargetOutlook value)?  $default,){
final _that = this;
switch (_that) {
case _TargetOutlook() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String targetId,  int? observability,  ObservationWindow? window)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _TargetOutlook() when $default != null:
return $default(_that.targetId,_that.observability,_that.window);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String targetId,  int? observability,  ObservationWindow? window)  $default,) {final _that = this;
switch (_that) {
case _TargetOutlook():
return $default(_that.targetId,_that.observability,_that.window);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String targetId,  int? observability,  ObservationWindow? window)?  $default,) {final _that = this;
switch (_that) {
case _TargetOutlook() when $default != null:
return $default(_that.targetId,_that.observability,_that.window);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _TargetOutlook implements TargetOutlook {
  const _TargetOutlook({required this.targetId, this.observability, this.window});
  factory _TargetOutlook.fromJson(Map<String, dynamic> json) => _$TargetOutlookFromJson(json);

@override final  String targetId;
@override final  int? observability;
@override final  ObservationWindow? window;

/// Create a copy of TargetOutlook
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$TargetOutlookCopyWith<_TargetOutlook> get copyWith => __$TargetOutlookCopyWithImpl<_TargetOutlook>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$TargetOutlookToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _TargetOutlook&&(identical(other.targetId, targetId) || other.targetId == targetId)&&(identical(other.observability, observability) || other.observability == observability)&&(identical(other.window, window) || other.window == window));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,targetId,observability,window);

@override
String toString() {
  return 'TargetOutlook(targetId: $targetId, observability: $observability, window: $window)';
}


}

/// @nodoc
abstract mixin class _$TargetOutlookCopyWith<$Res> implements $TargetOutlookCopyWith<$Res> {
  factory _$TargetOutlookCopyWith(_TargetOutlook value, $Res Function(_TargetOutlook) _then) = __$TargetOutlookCopyWithImpl;
@override @useResult
$Res call({
 String targetId, int? observability, ObservationWindow? window
});


@override $ObservationWindowCopyWith<$Res>? get window;

}
/// @nodoc
class __$TargetOutlookCopyWithImpl<$Res>
    implements _$TargetOutlookCopyWith<$Res> {
  __$TargetOutlookCopyWithImpl(this._self, this._then);

  final _TargetOutlook _self;
  final $Res Function(_TargetOutlook) _then;

/// Create a copy of TargetOutlook
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? targetId = null,Object? observability = freezed,Object? window = freezed,}) {
  return _then(_TargetOutlook(
targetId: null == targetId ? _self.targetId : targetId // ignore: cast_nullable_to_non_nullable
as String,observability: freezed == observability ? _self.observability : observability // ignore: cast_nullable_to_non_nullable
as int?,window: freezed == window ? _self.window : window // ignore: cast_nullable_to_non_nullable
as ObservationWindow?,
  ));
}

/// Create a copy of TargetOutlook
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$ObservationWindowCopyWith<$Res>? get window {
    if (_self.window == null) {
    return null;
  }

  return $ObservationWindowCopyWith<$Res>(_self.window!, (value) {
    return _then(_self.copyWith(window: value));
  });
}
}

// dart format on
