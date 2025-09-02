#!/usr/bin/perl

use strict;

my $always_on_count = shift;
unless( defined $always_on_count ){
    print STDERR "Usage: $0 <always_on_count>\n";
    exit(1);
}

my $hostname_output=`hostname`;
chomp($hostname_output);
my ($hostname) = split(/\./, $hostname_output);
if( $hostname =~ /AS[A-Z][[:xdigit:]]+$/i ){
    print "System appears to be an autoscaling instance.  Enabling autoshutdown\n";
    system("rm -f /etc/NO_AUTO_SHUTDOWN");
}
elsif( $hostname =~ /(\d+)$/ ){
    print "Found hostname number: $1\n";
    if( $1 == 0 ){
        print "Enabling autoshutdown (base image used to build base image for farm)\n";
        system("rm -f /etc/NO_AUTO_SHUTDOWN");
    }
    elsif( $1 <= $always_on_count ){
        print "Disabling autoshutdown ($1 <= $always_on_count always on)\n";
        system("touch /etc/NO_AUTO_SHUTDOWN");
    }
    else {
        print "Enabling autoshutdown ($1 > $always_on_count always on)\n";
        system("rm -f /etc/NO_AUTO_SHUTDOWN");
    }
}
else {
    print STDERR "Error parsing hostname: $hostname ($hostname_output)\n";
    exit(1);
}
