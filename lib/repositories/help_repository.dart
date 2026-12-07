import '../models/help_topic.dart';

abstract class HelpRepository {
  Future<List<HelpTopic>> getHelpTopics();
}
