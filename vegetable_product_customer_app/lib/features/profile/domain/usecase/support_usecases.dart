import 'package:fpdart/fpdart.dart';
import '../../../../core/errors/failures.dart';
import '../../../../core/usecase/usecase.dart';
import '../../../../remote/models/support_model/support_category_model.dart';
import '../../../../remote/models/support_model/support_ticket_model.dart';
import '../../../../remote/models/support_model/support_ticket_details_model.dart';
import '../../../../remote/repositories/repository_impl.dart';

class GetSupportCategoriesUseCase implements UseCase<List<SupportCategoryModel>, bool> {
  final Repository repository;

  GetSupportCategoriesUseCase(this.repository);

  @override
  Future<Either<Failure, List<SupportCategoryModel>>> call(bool params) async {
    return await repository.getSupportCategories(params);
  }
}

class CreateSupportTicketUseCase implements UseCase<CreateSupportTicketResponse, CreateSupportTicketParams> {
  final Repository repository;

  CreateSupportTicketUseCase(this.repository);

  @override
  Future<Either<Failure, CreateSupportTicketResponse>> call(CreateSupportTicketParams params) async {
    return await repository.createSupportTicket(params);
  }
}

class GetSupportTicketsUseCase implements UseCase<SupportTicketsListResponseModel, GetSupportTicketsParams> {
  final Repository repository;

  GetSupportTicketsUseCase(this.repository);

  @override
  Future<Either<Failure, SupportTicketsListResponseModel>> call(GetSupportTicketsParams params) async {
    return await repository.getSupportTickets(params);
  }
}

class GetSupportTicketDetailsUseCase implements UseCase<SupportTicketDetailsResponseModel, String> {
  final Repository repository;

  GetSupportTicketDetailsUseCase(this.repository);

  @override
  Future<Either<Failure, SupportTicketDetailsResponseModel>> call(String params) async {
    return await repository.getSupportTicketDetails(params);
  }
}

class ReplyToSupportTicketUseCase implements UseCase<SupportTicketReplyResponseModel, SupportTicketReplyParams> {
  final Repository repository;

  ReplyToSupportTicketUseCase(this.repository);

  @override
  Future<Either<Failure, SupportTicketReplyResponseModel>> call(SupportTicketReplyParams params) async {
    return await repository.replyToSupportTicket(params);
  }
}

class ReopenSupportTicketUseCase implements UseCase<SupportTicketReopenResponseModel, SupportTicketReopenParams> {
  final Repository repository;

  ReopenSupportTicketUseCase(this.repository);

  @override
  Future<Either<Failure, SupportTicketReopenResponseModel>> call(SupportTicketReopenParams params) async {
    return await repository.reopenSupportTicket(params);
  }
}

class CloseSupportTicketUseCase implements UseCase<SupportTicketCloseResponseModel, SupportTicketCloseParams> {
  final Repository repository;

  CloseSupportTicketUseCase(this.repository);

  @override
  Future<Either<Failure, SupportTicketCloseResponseModel>> call(SupportTicketCloseParams params) async {
    return await repository.closeSupportTicket(params);
  }
}
