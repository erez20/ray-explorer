import 'domain_error.dart';

sealed class DomainResponse<T> {
  const DomainResponse();
  T? get data;
}

class Success<T> extends DomainResponse<T> {
  @override
  final T data;
  const Success(this.data);
}

class Failure<T> extends DomainResponse<T> {
  final DomainError error;
  const Failure({required this.error});
  @override
  T? get data => null;
}

class Loading<T> extends DomainResponse<T> {
  @override
  final T? data;
  const Loading({this.data});
}
