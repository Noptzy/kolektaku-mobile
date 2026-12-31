import '../widgets/dock_item.dart';
import 'routes.dart';
import 'theme/app_icons.dart';

const appDestinations = [
  BottomDestination(
    label: 'Beranda',
    path: Routes.home,
    icon: AppIcons.home,
    iconOn: AppIcons.homeOn,
    hop: 4,
  ),
  BottomDestination(
    label: 'Jadwal',
    path: Routes.schedule,
    icon: AppIcons.calendar,
    iconOn: AppIcons.calendarOn,
    sway: 16 / 360,
  ),
  BottomDestination(
    label: 'Cari',
    path: Routes.search,
    icon: AppIcons.search,
    turn: -14 / 360,
  ),
  BottomDestination(
    label: 'Koleksi',
    path: Routes.collection,
    icon: AppIcons.library,
    iconOn: AppIcons.libraryOn,
    hop: 2,
    sway: -12 / 360,
  ),
  BottomDestination(
    label: 'Pengaturan',
    path: Routes.settings,
    icon: AppIcons.settings,
    iconOn: AppIcons.settingsOn,
    turn: 0.25,
  ),
];
