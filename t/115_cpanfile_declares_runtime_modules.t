#!/usr/bin/env perl
# Every module lib/ and bin/ load at runtime -- `use`, `require`, `use_module`,
# `require_module` -- is declared in the cpanfile: `requires`, or `recommends`
# for the optional ones. A module that is used but not declared is not
# installed by `cpanm --installdeps .`, so the packed binary lacks it and dies
# at start ("Can't locate namespace/autoclean.pm").
use strict;
use warnings;
use Test2::V0;
use File::Find ();
use Module::CoreList ();
use Path::Tiny qw( path );

my $root = path(__FILE__)->absolute->parent->parent;

# What the cpanfile declares, runtime phase only (the `on test` block is not).
my %declared;
my $in_phase = 0;
for my $line ( $root->child('cpanfile')->lines_utf8 ) {
  $in_phase = 1 if $line =~ /^\s*on\s+/;
  next if $in_phase;
  $declared{$1} = 1 if $line =~ /^\s*(?:requires|recommends)\s+'([\w:]+)'/;
}
ok scalar( keys %declared ) > 10, 'cpanfile parsed' or diag(join " ", sort keys %declared);

# What the code loads: use/require lines, plus names handed to the runtime
# loaders as a literal.
my %loaded;
my @files;
File::Find::find( { no_chdir => 1, wanted => sub { push @files, $_ if /\.pm\z/ } }, $root->child('lib')->stringify );
push @files, $root->child('bin/knarr')->stringify;
for my $file (@files) {
  my $in_pod = 0;
  for my $line ( path($file)->lines_utf8 ) {
    if ( $line =~ /^=(\w+)/ ) { $in_pod = $1 ne 'cut'; next }
    next if $in_pod || $line =~ /^\s*#/;
    while ( $line =~ /\b(?:use|require|use_module|require_module)\s*\(?\s*['"]?(namespace::\w+|[A-Z]\w*(?:::\w+)*)/g ) {
      $loaded{$1} ||= $file;
    }
  }
}
ok scalar( keys %loaded ) > 10, 'loaded modules found' or diag(join " ", sort keys %loaded);

# Core with the perl the cpanfile asks for, ours (Langertha::Knarr::*), and
# Langertha::* / Moose::Role style submodules of a declared distribution.
my ($min) = $root->child('cpanfile')->slurp_utf8 =~ /^requires\s+'perl',\s*'([\d.]+)'/m;
$min ||= '5.024';
my @missing;
for my $m ( sort keys %loaded ) {
  next if $m =~ /\ALangertha::Knarr(?:::|\z)/;
  my $first = Module::CoreList->first_release($m);
  next if defined $first && $first <= $min;
  next if $declared{$m};
  next if grep { index( $m, "$_\::" ) == 0 } keys %declared;
  push @missing, "$m (used in $loaded{$m})";
}
is \@missing, [], 'every runtime module is declared in the cpanfile';

done_testing;
