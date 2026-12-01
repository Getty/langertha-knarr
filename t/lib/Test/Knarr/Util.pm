package Test::Knarr::Util;
# ABSTRACT: Small helpers several Knarr tests share
use strict;
use warnings;
use Exporter 'import';
use IO::Socket::INET;

our @EXPORT_OK = qw( drain free_port );

=head1 SYNOPSIS

    use FindBin;
    use lib "$FindBin::Bin/lib";
    use Test::Knarr::Util qw( drain free_port );

    my $text = drain( $handler->handle_stream_f( $session, $request )->get );
    my $port = free_port();

=head2 drain

    my $text = drain($stream);

Reads a L<Langertha::Knarr::Stream> to its end and returns every chunk
joined into one string.

=cut

sub drain {
  my ($stream) = @_;
  my $text = '';
  while ( defined( my $c = $stream->next_chunk_f->get ) ) { $text .= $c }
  return $text;
}

=head2 free_port

    my $port = free_port();

A loopback TCP port that was free a moment ago: bound on port 0, read and
closed again, for a server the test starts in another process.

=cut

sub free_port {
  my $s = IO::Socket::INET->new( Listen => 1, LocalAddr => '127.0.0.1', LocalPort => 0 )
    or die "free_port: $!";
  my $p = $s->sockport;
  $s->close;
  return $p;
}

1;
