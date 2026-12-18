import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../data/services/api_client.dart';
import '../../../../domain/models/discovery_models.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../core/app_state.dart';
import '../../../core/widgets/google_maps_route.dart';

String _money(double price, String currency) =>
    NumberFormat.simpleCurrency(name: currency, decimalDigits: 0).format(price);

String _error(Object error, bool isEn) => error is ApiException
    ? error.message
    : (isEn ? 'Failed to fetch data. Please retry.' : 'Gagal mengambil data. Coba lagi.');

Future<void> showNearbyActivity(
  BuildContext context,
  NitikaraAppState appState,
  NearbyActivity activity,
) {
  final l10n = AppLocalizations.of(context);
  final isEn = Localizations.localeOf(context).languageCode == 'en';
  return showDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(activity.title),
      content: SingleChildScrollView(
        child: Text(
          [
            if (activity.price case final price?)
              price == 0
                  ? (isEn ? 'Free entry' : 'Gratis masuk')
                  : '${isEn ? 'From' : 'Mulai'} ${_money(price, activity.currency)} ${activity.priceDescription}'
                      .trim(),
            if (activity.rating case final rating?)
              'Rating ${rating.toStringAsFixed(1)}/5',
            if (activity.description.isNotEmpty) activity.description,
            if (activity.placeDetails.isNotEmpty) activity.placeDetails,
          ].join('\n\n'),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx),
          child: Text(l10n.close),
        ),
        if (activity.lat != null && activity.lng != null) ...[
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              appState.queueTransitDestination(
                name: activity.title,
                lat: activity.lat!,
                lng: activity.lng!,
              );
              context.go('/transit');
            },
            child: Text(l10n.routeAction),
          ),
          TextButton(
            onPressed: () => openGoogleMapsRoute(
              ctx,
              originLat: appState.discoveryLat,
              originLng: appState.discoveryLng,
              destinationLat: activity.lat!,
              destinationLng: activity.lng!,
              transit: false,
            ),
            child: Text(l10n.openGoogleMaps),
          ),
        ],
      ],
    ),
  );
}

class HotelRateButton extends StatelessWidget {
  const HotelRateButton({super.key, required this.appState});
  final NitikaraAppState appState;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final isEn = Localizations.localeOf(context).languageCode == 'en';
    final search = appState.hotelRateSearch;
    return Align(
      alignment: Alignment.centerLeft,
      child: OutlinedButton.icon(
        onPressed: appState.isLoadingContext ? null : () => _selectDates(context),
        icon: appState.isLoadingContext
            ? const SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : const Icon(Icons.calendar_month_outlined, size: 18),
        label: Text(
          search == null
              ? l10n.checkHotelRates
              : '${search.checkin} - ${search.checkout} · ${search.adults} ${isEn ? 'adults' : 'dewasa'}',
        ),
      ),
    );
  }

  Future<void> _selectDates(BuildContext context) async {
    final l10n = AppLocalizations.of(context);
    final isEn = Localizations.localeOf(context).languageCode == 'en';
    final today = DateUtils.dateOnly(DateTime.now());
    final end = DateTime(today.year + 1, today.month, today.day);
    final previous = appState.hotelRateSearch;
    final startDate = previous == null
        ? DateUtils.dateOnly(appState.activeTrip.startDate)
        : DateTime.parse(previous.checkin);
    final endDate = previous == null
        ? DateUtils.dateOnly(appState.activeTrip.endDate)
        : DateTime.parse(previous.checkout);
    final selection = await showDateRangePicker(
      context: context,
      firstDate: today,
      lastDate: end,
      initialDateRange: !startDate.isBefore(today) &&
              !endDate.isAfter(end) &&
              endDate.isAfter(startDate)
          ? DateTimeRange(start: startDate, end: endDate)
          : null,
      helpText: isEn ? 'Stay dates' : 'Tanggal menginap',
    );
    if (!context.mounted || selection == null) return;
    if (!selection.end.isAfter(selection.start)) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isEn
                ? 'Choose a check-out date after check-in.'
                : 'Pilih tanggal check-out setelah check-in.',
          ),
        ),
      );
      return;
    }
    final adults = await showDialog<int>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: Text(l10n.passengersLabel),
        children: List.generate(
          9,
          (index) => SimpleDialogOption(
            onPressed: () => Navigator.pop(ctx, index + 1),
            child: Text(l10n.adultsCount(index + 1)),
          ),
        ),
      ),
    );
    if (!context.mounted || adults == null) return;
    try {
      await appState.searchHotelRates((
        checkin: travelDate(selection.start),
        checkout: travelDate(selection.end),
        adults: adults,
      ));
    } catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(_error(error, isEn))),
        );
      }
    }
  }
}
