import 'package:blockchain_utils/helper/extensions/extensions.dart';
import 'package:ton_wallet_sdk/src/tuple/tuple/tuple.dart';
import 'package:ton_wallet_sdk/src/tuple/tuple/tuple_reader.dart';

class RunMethodResponse {
  final List<TupleItem> items;
  final int exitCode;
  RunMethodResponse({required List<TupleItem> items, required this.exitCode})
    : items = items.immutable;

  TupleReader reader() => TupleReader(items);
}
