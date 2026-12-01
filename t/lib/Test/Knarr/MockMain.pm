package Test::Knarr::MockMain;
# ABSTRACT: The "main" entry of a MooX::Cmd chain that the knarr commands read
use strict;
use warnings;

=head1 SYNOPSIS

    use FindBin;
    use lib "$FindBin::Bin/lib";
    use Test::Knarr::MockMain;

    Langertha::Knarr::CLI::Cmd::Check->new
      ->execute( [], [ Test::Knarr::MockMain->new($config_file) ] );

=head1 DESCRIPTION

Stands in for L<Langertha::Knarr::CLI> in a command chain: C<config> is the
config file path the command was given, C<verbose> is off.

=cut

sub new { bless { config => $_[1], verbose => 0 }, $_[0] }
sub config  { $_[0]->{config} }
sub verbose { $_[0]->{verbose} }

1;
