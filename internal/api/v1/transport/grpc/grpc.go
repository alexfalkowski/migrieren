package grpc

import (
	"github.com/alexfalkowski/go-service/v4/context"
	"github.com/alexfalkowski/go-service/v4/net/grpc"
	"github.com/alexfalkowski/go-service/v4/net/grpc/codes"
	"github.com/alexfalkowski/go-service/v4/net/grpc/meta"
	"github.com/alexfalkowski/go-service/v4/net/grpc/status"
	"github.com/alexfalkowski/go-service/v4/transport/auth"
	v1 "github.com/alexfalkowski/migrieren/v2/api/migrieren/v1"
	"github.com/alexfalkowski/migrieren/v2/internal/api/v1/migrate"
	"github.com/alexfalkowski/migrieren/v2/internal/diagnostics"
)

// Register registers server as the migrieren.v1 gRPC service implementation.
func Register(policy *grpc.MethodPolicy, registrar grpc.ServiceRegistrar, server *Server) {
	// Deny new methods until they have an explicit permission.
	policy.SetServiceAuth(&v1.Service_ServiceDesc, auth.JWT)
	policy.SetAuth(v1.Service_Migrate_FullMethodName, auth.JWT, migrate.PermissionMigrate)
	policy.SetAuth(v1.Service_ApplyMigrations_FullMethodName, auth.JWT, migrate.PermissionApply)
	policy.SetAuth(v1.Service_PlanMigrations_FullMethodName, auth.JWT, migrate.PermissionRead)
	policy.SetAuth(v1.Service_Status_FullMethodName, auth.JWT, migrate.PermissionRead)
	policy.SetAuth(v1.Service_ListDatabases_FullMethodName, auth.JWT, migrate.PermissionRead)

	v1.RegisterServiceServer(registrar, server)
}

// NewServer constructs a gRPC transport adapter around service.
func NewServer(service *migrate.Migrator) *Server {
	return &Server{migrator: service}
}

// Server implements the migrieren.v1 gRPC service.
//
// It delegates migration work to the versioned API migrator and maps domain
// errors to gRPC status codes.
type Server struct {
	v1.UnimplementedServiceServer
	migrator *migrate.Migrator
}

func (s *Server) error(err error) error {
	if migrate.IsInvalidVersion(err) {
		return status.Error(codes.InvalidArgument, err.Error())
	}

	if migrate.IsNotFound(err) {
		return status.SafeError(codes.NotFound, err)
	}

	if migrate.IsCanceled(err) {
		return status.SafeError(codes.Canceled, err)
	}

	if migrate.IsDeadlineExceeded(err) {
		return status.SafeError(codes.DeadlineExceeded, err)
	}

	return status.SafeError(codes.Internal, err)
}

func setFailureTrailer(ctx context.Context, values diagnostics.Values) {
	_ = grpc.SetTrailer(ctx, meta.New(values.Map()))
}
