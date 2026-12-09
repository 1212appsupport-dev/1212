/// Privileges come from Firebase's verified ID token, never editable profile data.
bool isOwnerAdminClaims(Map<String, dynamic> claims) {
  final provider = (claims['firebase'] as Map?)?['sign_in_provider'];
  return (provider == 'google.com' &&
          claims['email_verified'] == true &&
          claims['email'] == 'jtccheung5@gmail.com') ||
      (provider == 'phone' && claims['phone_number'] == '+85269274083');
}
