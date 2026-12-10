use strict;
use warnings;
use File::Find;
use constant true => 1;
use constant false => 0;

my @files = ();

print("Collecting...\n");
find(\&collect, ".");

sub collect {
	unless (/\.repatch/) {
		return;
	}
	my $file = $File::Find::name;
    if ($file =~ /Intermediate-llvm/) {
		return;
	}
    push @files, $file;
}

print("Processing...\n");
foreach my $file (@files) {
	my @lines = ();
	open (MYFILE, $file);
	my $replace = false;
	while (<MYFILE>) {
		if (/<Value property="drift_amount"  type="number" >/) {
			$replace = true;	
		}
		elsif ($replace) {
			$_ = "                64\n";
			$replace = false;
		}
		push @lines, $_;
	}
	close MYFILE;
	open (MYFILE, ">$file");
	foreach my $line (@lines) {
		print MYFILE $line;
	}
	close MYFILE;
}

print @files." patches\n";