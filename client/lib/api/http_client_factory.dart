/// Un client HTTP par plateforme : dart:io n’existe pas dans un navigateur.
library;

export 'package:gollist/api/http_client_factory_web.dart'
    if (dart.library.io) 'package:gollist/api/http_client_factory_io.dart';
