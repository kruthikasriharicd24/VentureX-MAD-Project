import 'package:flutter_test/flutter_test.dart';
import 'package:venturex/core/mvi.dart';

class _State extends UiState {
  const _State(this.count);
  final int count;
  @override
  bool operator ==(Object other) => other is _State && other.count == count;
  @override
  int get hashCode => count;
}

class _Increment extends UiEvent {
  const _Increment();
}

class _Toast extends UiEffect {
  const _Toast(this.message);
  final String message;
}

class _Counter extends MviController<_State, UiEvent, UiEffect> {
  _Counter() : super(const _State(0));

  @override
  void dispatch(UiEvent event) {
    if (event is _Increment) {
      setState(_State(state.count + 1));
      emitEffect(const _Toast('incremented'));
    }
  }
}

void main() {
  test('state is immutable and updates only on change', () {
    final controller = _Counter();
    var builds = 0;
    controller.addListener(() => builds++);
    controller.dispatch(const _Increment());
    controller.dispatch(const _Increment());
    expect(controller.state.count, 2);
    expect(builds, 2);

    final before = controller.state;
    controller.setState(const _State(2));
    expect(identical(before, controller.state), isTrue);
    expect(builds, 2);
    controller.dispose();
  });

  test('effects are one-off streams', () async {
    final controller = _Counter();
    final effects = <String>[];
    controller.effects.listen((effect) {
      if (effect is _Toast) effects.add(effect.message);
    });
    controller.dispatch(const _Increment());
    await Future<void>.delayed(Duration.zero);
    expect(effects, ['incremented']);
    controller.dispose();
  });
}
