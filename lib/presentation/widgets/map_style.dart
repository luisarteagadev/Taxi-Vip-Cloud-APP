/// Estilo de Google Maps para el tema oscuro: asfalto grafito, calles en
/// gris, etiquetas apagadas y sin puntos de interés que distraigan. Así el
/// mapa no deslumbra de noche y la ruta en ámbar es lo que se ve.
const mapStyleDark = '''
[
  {"elementType": "geometry", "stylers": [{"color": "#1b1d21"}]},
  {"elementType": "labels.icon", "stylers": [{"visibility": "off"}]},
  {"elementType": "labels.text.fill", "stylers": [{"color": "#8f938c"}]},
  {"elementType": "labels.text.stroke", "stylers": [{"color": "#15171a"}]},
  {"featureType": "administrative", "elementType": "geometry", "stylers": [{"color": "#30343a"}]},
  {"featureType": "administrative.locality", "elementType": "labels.text.fill", "stylers": [{"color": "#b5b9b2"}]},
  {"featureType": "poi", "stylers": [{"visibility": "off"}]},
  {"featureType": "poi.park", "elementType": "geometry", "stylers": [{"visibility": "on"}, {"color": "#1d2622"}]},
  {"featureType": "road", "elementType": "geometry.fill", "stylers": [{"color": "#33373d"}]},
  {"featureType": "road", "elementType": "geometry.stroke", "stylers": [{"color": "#212428"}]},
  {"featureType": "road", "elementType": "labels.text.fill", "stylers": [{"color": "#9a9e97"}]},
  {"featureType": "road.arterial", "elementType": "geometry.fill", "stylers": [{"color": "#3d4148"}]},
  {"featureType": "road.highway", "elementType": "geometry.fill", "stylers": [{"color": "#4a4f56"}]},
  {"featureType": "road.highway", "elementType": "geometry.stroke", "stylers": [{"color": "#2a2d32"}]},
  {"featureType": "road.highway", "elementType": "labels.text.fill", "stylers": [{"color": "#c4c7c0"}]},
  {"featureType": "transit", "stylers": [{"visibility": "off"}]},
  {"featureType": "water", "elementType": "geometry", "stylers": [{"color": "#0f1418"}]},
  {"featureType": "water", "elementType": "labels.text.fill", "stylers": [{"color": "#5d6168"}]}
]
''';
