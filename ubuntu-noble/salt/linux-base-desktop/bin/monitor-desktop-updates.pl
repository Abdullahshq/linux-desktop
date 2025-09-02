#!/usr/bin/perl

use strict;

$| = 1;

use AnyEvent;
use Linux::Inotify2;
use Set::Scalar;

our $POLL_DELAY = 4;
our $desktop_dir = $ENV{'HOME'}.'/Desktop';
our $CURRENT_FILE_SET = Set::Scalar->new;
our $DESKTOP_TYPE;
our $DESKTOP_ARGS;

#------------------------------------------------------------
# Pre init
#------------------------------------------------------------

my $xfdesktop_check = `pgrep -u $ENV{USER} xfdesktop` || 0;
my $pcmanfm_check = `pgrep -u $ENV{USER} pcmanfm` || 0;
if( $xfdesktop_check ){
    $DESKTOP_TYPE = 'xfce4';
}
elsif( $pcmanfm_check ){
    $DESKTOP_TYPE = 'pcmanfm';
    $DESKTOP_ARGS = `ps --no-headers -o cmd $pcmanfm_check`;
    chomp( $DESKTOP_ARGS );
}
else {
    print STDERR "Error: no support for current desktop, or no X display running for session.\n";
    exit(1);
}

#------------------------------------------------------------
# Main
#------------------------------------------------------------

my $event_condition_var = AnyEvent->condvar;    # use to exit loop.

# create a new object
my $inotify = new Linux::Inotify2
   or die "unable to create new inotify object: $!";
 
# add watchers
unless( -d $desktop_dir ){
    print STDERR "*** Error: $desktop_dir does not exist.  Nothing to monitor.\n";
    exit(1);
}


$inotify->watch ($desktop_dir, IN_DELETE|IN_CREATE, sub {
    my $e = shift;
    my $name = $e->fullname;
    # We don't want to track inotify changes to desktop because
    # these are already refreshed by the desktop app also listenting
    # to inotify...   So, ignore these for now and reupdate
    # directory listing.
    update_desktop_file_set();
});


# integration into AnyEvent (works with EV, Glib, Tk, POE...)
my $inotify_w = AE::io $inotify->fileno, 0, sub { $inotify->poll };


my $poll_for_remote_nfs_updates = AnyEvent->timer(
        after => $POLL_DELAY,
        interval => $POLL_DELAY,
        cb => \&check_for_remotenfs_updates,
);

update_desktop_file_set();

$event_condition_var->recv;     # wait for loop to exit
exit;
 

#------------------------------------------------------------
# Subs
#------------------------------------------------------------

sub refresh_desktop_view {
    if( $DESKTOP_TYPE eq 'xfce4' ){
        system("xfdesktop --reload");
    }
    elsif( $DESKTOP_TYPE eq 'pcmanfm' ){
        system("pkill -u $ENV{USER} pcmanfm");
        my $launch_cmd = "$DESKTOP_ARGS &";
        system($launch_cmd);
    }
}

sub check_for_remotenfs_updates {
    my @dir_entries = _read_desktop_dir_contents();
    my $checking_file_set = Set::Scalar->new( @dir_entries );
    if( ! $CURRENT_FILE_SET->is_equal( $checking_file_set ) ){
        $CURRENT_FILE_SET = $checking_file_set;
        refresh_desktop_view();
    }

}

sub update_desktop_file_set {
    my @dir_entries = _read_desktop_dir_contents();
    $CURRENT_FILE_SET->clear;
    $CURRENT_FILE_SET->insert( @dir_entries );
}

sub _read_desktop_dir_contents {
    my $dir_fh;
    opendir($dir_fh, $desktop_dir) or warn "Failed to open dir: $desktop_dir  $!\n";
    
    # ignore any 'dot' directories and files as they aren't displayed by the desktop.
    my @dir_entries = grep { $_ !~ /^\./ } readdir($dir_fh);

    closedir($dir_fh);

    return @dir_entries;
}
