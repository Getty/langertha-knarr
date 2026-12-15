#!/usr/bin/env perl
use strict;
use warnings;
use Test2::V0;
use JSON::MaybeXS;

use Langertha::Knarr::Request;
use Langertha::Engine::Ollama;

# Guards the routed-Ollama per-request generation-param contract (karr #9).
#
# Contract: a per-request temperature and max_tokens reach the Ollama body as
# options.temperature and options.num_predict. Hazard: passed as top-level
# chat_f kwargs outside the canonical controls, they land top-level in the body
# (where Ollama never looks) and max_tokens is never renamed -- both silently
# dropped. chat_f extracts the canonical per-request "controls" and
# Engine::Ollama::chat_request places them: temperature -> options.temperature,
# max_tokens -> options.num_predict.
#
# This test is key-free and makes no network call: chat_request only builds
# a Langertha::Request::HTTP (isa HTTP::Request) object, it never sends it.
# Ollama's api_key_required is 0, so no credentials are needed either.

my $ollama = Langertha::Engine::Ollama->new( model => 'llama3.3', url => 'http://localhost:11434' );

subtest 'Knarr side: chat_f_args forwards temperature and max_tokens to Ollama' => sub {
  my $req = Langertha::Knarr::Request->new(
    protocol    => 'openai',
    model       => 'llama3.3',
    messages    => [ { role => 'user', content => 'hi' } ],
    temperature => 0.7,
    max_tokens  => 100,
  );

  # Proves both that Knarr passes the params through chat_f_args, and that
  # Ollama's capability gate (temperature / response_size) lets them pass --
  # a regression in either place would drop them from this list.
  my @args = $req->chat_f_args($ollama);
  my %args = @args;
  is $args{temperature}, 0.7,  'temperature present in chat_f_args';
  is $args{max_tokens},  100,  'max_tokens present in chat_f_args';
};

subtest 'Wire contract: controls land in options, not top-level' => sub {
  my $request = $ollama->chat_request(
    $ollama->chat_messages( { role => 'user', content => 'hi' } ),
    controls => { temperature => 0.7, max_tokens => 100 },
  );
  my $body = decode_json($request->content);

  is $body->{options}{temperature}, 0.7, 'temperature placed at options.temperature';
  is $body->{options}{num_predict}, 100, 'max_tokens renamed to options.num_predict';

  # This is exactly the historical bug: a top-level drop / missing rename.
  ok !exists $body->{temperature}, 'no top-level temperature key';
  ok !exists $body->{max_tokens},  'no top-level max_tokens key';
};

done_testing;
