#!/usr/bin/perl

use Fcntl qw(:flock);

use strict;

our $subuid_range_size = '2065536';

my $username = shift;
unless( $username =~ /\w/ ){
    print STDERR "Usage: $0 <username>\n";
    exit(1);
}

my $user_id = `id -u $username 2> /dev/null`;
chomp($user_id);
unless( $user_id > 0 ){
    print STDERR "$username does not have a uid associated to it?!\n";
    exit(2);
}

my $subuid_fh;
my $subgid_fh;
open($subuid_fh, "+<", '/etc/subuid')
    or die "Can't open /etc/subuid: $!\n";

flock( $subuid_fh, LOCK_EX ) or die "Can't lock /etc/subuid exclusively";

my $contents = '';
my $current_max_subuid = 0;
my $user_root_entry_found = 0;
my $user_range_entry_found = 0;
my $contents_changed = 0;
while( my $line = <$subuid_fh> ){
    if( $line =~ /^$username:(\d+):1$/ ){
        my $start_subuid=$1;
        # always ensure entry matches uid for users that change uid (delete/recreate in ad)
        $line = "$username:$user_id:1\n";
        $user_root_entry_found = 1;
        if( $user_id != $start_subuid ){ $contents_changed = 1; }
    }
    elsif( $line =~ /^(.+?):(\d+):(\d\d+)$/ ){
        my $entry_username = $1;
        my $start_subuid=$2;
        my $count_in_range=$3;
        my $end_subuid = $start_subuid + $count_in_range;
        if( $end_subuid > $current_max_subuid ){  $current_max_subuid = $end_subuid }
        if( $1 eq $username ){ $user_range_entry_found = 1; }
    }
    $contents .= $line;
}
unless( $user_root_entry_found ){
    $contents .= "$username:$user_id:1\n";
    $contents_changed = 1;
}

if( $current_max_subuid < $subuid_range_size ){
    # always want to reserve first set of IDs for normal range
    $current_max_subuid = $subuid_range_size;
}
unless( $user_range_entry_found ){
    $contents .= "$username:$current_max_subuid:$subuid_range_size\n";
    $contents_changed = 1;
}

if( $contents_changed ){
    seek($subuid_fh, 0, 0);
    print $subuid_fh $contents;
    truncate($subuid_fh, length($contents));
    # keep them in sync... assumes our apporto setup
    system("cp /etc/subuid /etc/subgid");
}

close($subuid_fh);
