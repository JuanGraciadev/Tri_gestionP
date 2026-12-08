class AppConstants {
  // App Info
  static const String appName = 'TRIGESTION';
  static const String appVersion = '1.0.0';
  
  // Storage Keys
  static const String accessTokenKey = 'access_token';
  static const String refreshTokenKey = 'refresh_token';
  static const String userIdKey = 'user_id';
  static const String userRoleKey = 'user_role';
  static const String userNameKey = 'user_name';
  static const String userEmailKey = 'user_email';
  
  // Roles
  static const int roleAdmin = 1;
  static const int roleTrabajador = 2;
  static const int roleCliente = 3;
  
  // Estados de Venta
  static const String estadoPendiente = 'Pendiente';
  static const String estadoEnProceso = 'En Proceso';
  static const String estadoEntregado = 'Entregado';
  static const String estadoCancelado = 'Cancelado';
  
  // Estados de Pago
  static const String pagosPendiente = 'Pendiente';
  static const String pagosConfirmado = 'Confirmado';
  static const String pagosRechazado = 'Rechazado';
  
  // Métodos de Pago
  static const String metodoPagoEfectivo = 'Efectivo';
  static const String metodoPagoTransferencia = 'Transferencia';
  static const String metodoPagoTarjeta = 'Tarjeta';
  
  // Estados de Producción
  static const String produccionEnProceso = 'En Producción';
  static const String produccionFinalizada = 'Finalizada';
  static const String produccionCancelada = 'Cancelada';
  
  // Paginación
  static const int itemsPerPage = 20;
  static const int itemsPerPageGrid = 12;
  
  // Timeouts
  static const int connectTimeout = 30000; // 30 segundos
  static const int receiveTimeout = 30000;
  static const int sendTimeout = 30000;
  
  // Cache
  static const int cacheMaxAge = 300; // 5 minutos
  
  // Validaciones
  static const int minPasswordLength = 8;
  static const int maxPasswordLength = 50;
  static const int minUsernameLength = 3;
  static const int maxUsernameLength = 50;
  
  // Formatos
  static const String dateFormat = 'dd/MM/yyyy';
  static const String dateTimeFormat = 'dd/MM/yyyy HH:mm';
  static const String timeFormat = 'HH:mm';
  static const String currencySymbol = 'Q';
  
  // Imágenes por defecto
  static const String defaultProductImage = 'assets/images/default_product.png';
  static const String defaultUserAvatar = 'assets/images/default_avatar.png';
  static const String logoPath = 'assets/images/logo.png';
}
