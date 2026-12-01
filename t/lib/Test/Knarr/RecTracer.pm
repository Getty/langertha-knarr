package Test::Knarr::RecTracer;
# ABSTRACT: A tracer for Handler::Tracing that records what end_trace was given
use Moose;

=head1 SYNOPSIS

    use FindBin;
    use lib "$FindBin::Bin/lib";
    use Test::Knarr::RecTracer;

    my $tracer = Test::Knarr::RecTracer->new;
    my $h = Langertha::Knarr::Handler::Tracing->new( wrapped => $handler, tracing => $tracer );
    ...
    $tracer->ended;   # the options of the last end_trace, as a HashRef

=cut

has ended => ( is => 'rw' );
sub start_trace { {} }
sub end_trace   { my ( $self, $t, %o ) = @_; $self->ended( \%o ) }
__PACKAGE__->meta->make_immutable;

1;
