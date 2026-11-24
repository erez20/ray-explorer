abstract class StreamUseCase<T, Params> {
  Stream<T> stream(Params params);
}
