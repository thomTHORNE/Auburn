// The providers built into Auburn. This list is the one place in the app that names a provider.
import 'builtin/intervals_icu.dart';
import 'contract.dart';

List<Provider> builtInProviders() => [IntervalsIcuProvider()];
