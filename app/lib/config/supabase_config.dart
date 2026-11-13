/// Datos de conexión al backend en Supabase.
///
/// La "publishable key" es pública por diseño: solo permite lo que las
/// políticas de seguridad (RLS) de la base de datos autoricen.
/// Las llaves secretas NUNCA van aquí, solo en las Edge Functions.
class SupabaseConfig {
  static const url = 'https://zznoomypmnujmlzfdpym.supabase.co';
  static const publishableKey =
      'sb_publishable_Q1duSBVBUcLN8CLzhXiJ4Q_2L_tl7Cy';
}
