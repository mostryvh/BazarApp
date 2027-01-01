import 'package:flutter_bloc/flutter_bloc.dart';

class MainNavigationCubit extends Cubit<int> {
  MainNavigationCubit() : super(0);

  void selectTab(int index) {
    if (index >= 0 && index < 4 && index != state) {
      emit(index);
    }
  }
}
