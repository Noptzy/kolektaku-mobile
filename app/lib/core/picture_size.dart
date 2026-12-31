final _sized = RegExp(r'/t/p/(w\d+|original)/');

String pictureAt(String url, String size) =>
    url.replaceFirst(_sized, '/t/p/$size/');

bool isTinyPicture(String url) => url.contains('/banners/episodes/');
