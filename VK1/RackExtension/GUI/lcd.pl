# Copyright 2012 Blamsoft, Inc.

use strict;
use warnings;
use constant true => 1;
use constant false => 0;

# procedure:
# pack boxes tightly, then add 1 pixel space
# formula:
# (additional pixel)*(common coeff)*(image pixels)
my $xdiff = (6.5/5)*0.019*160;	
my $ydiff = (9/7)*0.019*224;	

my $num_rows = 6; # 8
my $num_cols = 18; # 21

# generate LCD.sg

my @sg = ();

push @sg, "<scenegraph version=\"1.0\">";
push @sg, "  <translationNode id=\"Characters\">";
push @sg, "    <translation distance=\"0 0 0\"/>";
push @sg, "    <!-- LCD -->";

# chr($i) 32-126
my $y = 0;
for (my $i = 0; $i < $num_rows; $i++) {
	my $x = 0;
	for (my $j = 0; $j < $num_cols; $j++) {
		push @sg, "    <translationNode id=\"$i\_$j\">";
		push @sg, "      <translation distance=\"$x $y 0\"/>";
	  	push @sg, "      <scenegraphNode id=\"$i\_$j\">";
	    push @sg, "        <scenegraph file=\"Character.sg\"/>";
	    push @sg, "      </scenegraphNode>";
		push @sg, "    </translationNode>";
		$x += $xdiff;
	}
	$y += $ydiff;
}

push @sg, "  </translationNode>"; 
push @sg, "</scenegraph>";

open (MYFILE, ">./resources/scenegraphs/LCD.sg");
foreach my $line (@sg) {
	print MYFILE $line."\n";
}
print MYFILE "\n";
close MYFILE;

# generate materials_Character.library

my @mat = ();
my $frames_count = 0;

push @mat, '<materials version="1.0" namespace="propellerhead">';
for (my $i = 0; $i < 128; $i++) {
	unless (chr($i) =~ /[0-9a-zA-Z ]/) {
		next;
	}		 
	push @mat, "  <phong id=\"Character_$i\" template=\"\" lod=\"0\">";
	push @mat, '    <opacity value="255"/>';
	push @mat, "    <opacityMap file=\"Character_$i.tga\"/>";
	push @mat, '    <reflectionMask file=""/>';
	push @mat, '    <normalMap file=""/>';
	push @mat, '    <diffuse rgb="0 0 0"/>';
	push @mat, "    <diffuseMap file=\"Character_$i.tga\"/>";
	push @mat, '    <specular rgb="0 0 0"/>'; 
	push @mat, "    <specularMap file=\"Character_$i.tga\"/>";
	push @mat, '    <shininess value="0"/>';
	push @mat, '    <shininessMap file=""/>';
	push @mat, '    <emission rgb="0 0 0"/>';
	push @mat, '    <emissionMap file=""/>';
	push @mat, '    <emissionIntensity value="0.0"/>';
	push @mat, '    <translucency rgb="0 0 0"/>';
	push @mat, '    <translucencyMap file=""/>';
	push @mat, '    <absorption value="0.0"/>';
	push @mat, '    <refractionMap file=""/>';
	push @mat, '    <refraction rgb="0 0 0"/>';
	push @mat, '    <refractionIndex value="0.0"/>';
	push @mat, '    <refractionIntensity value="0.0"/>';
	push @mat, '  </phong>';
	$frames_count++;
}
push @mat, '</materials>';

open (MYFILE, ">./resources/materials/materials_Character.library");
foreach my $line (@mat) {
	print MYFILE $line."\n";
}
print MYFILE "\n";
close MYFILE;

# generate Character.sg

my @animation = ();

push @animation, '<scenegraph version="1.0">';
push @animation, '  <animationNode id="Character">';
push @animation, "    <frames count=\"$frames_count\"/>";
push @animation, '    <materialKeys target="Character_material">';
my $j=1;
for (my $i = 0; $i < 128; $i++) {
	unless (chr($i) =~ /[0-9a-zA-Z ]/) {
		next;
	}
	push @animation, "      <key frame=\"$j\" value=\"propellerhead.Character_$i\"/>";
	$j++;
}
push @animation, '    </materialKeys>';
		
		
		
push @animation, '    <materialNode id="Character_material">';
push @animation, '      <material name="propellerhead.Character_32"/>';
push @animation, '      <decalNode id="Character_decal">';
push @animation, '        <drawOrder order="afterOpaque"/>';
push @animation, '        <layer value="0"/>';
push @animation, '        <geometryNode id="Hole_Lamp_03_geom">';
push @animation, '		    <shadows caster="false" receiver="false"/>';
push @animation, '		    <collada file="Character.dae" geometry="Hole_Lamp_03"/>';
push @animation, '	      </geometryNode>';
push @animation, '      </decalNode>';
push @animation, '    </materialNode>';
push @animation, '  </animationNode>';
push @animation, '</scenegraph>';

open (MYFILE, ">./resources/scenegraphs/Character.sg");
foreach my $line (@animation) {
	print MYFILE $line."\n";
}
print MYFILE "\n";
close MYFILE;

# process hdgui.lua

# "-- LCD" thru "-- End LCD"

my @hdgui = ();

open (MYFILE, "./resources/scripts/hdgui.lua");
while (<MYFILE>) {
	chomp;
	push @hdgui, $_;
}
close MYFILE;

my $ignore = false;
my $max = $frames_count - 1;
open (MYFILE, ">./resources/scripts/hdgui.lua");
foreach my $line (@hdgui) {
	if ($line =~ /-- End LCD/) {
		$ignore = false;
	}
	if (!$ignore) {
		print MYFILE $line."\n";
	}
	if ($line =~ /-- LCD/) {
		my @elements = ();
		my $space = "        ";
		for (my $i = 0; $i < $num_rows; $i++) {
			for (my $j = 0; $j < $num_cols; $j++) {
				push @elements, $space."jbox.sequence_meter{";
				push @elements, $space."    graphics={";
				push @elements, $space."        main_node=\"/root/LCD/LCD/Characters/$i\_$j/$i\_$j\",";
				#push @elements, $space."        boundaries={left=-0.1, right=0.1, bottom=-0.1, top=0.1}";
				push @elements, $space."    },";
				push @elements, $space."    value = \"/custom_properties/character_$i\_$j\",";
				push @elements, $space."    -- ui_name = \"LCD $i $j\"";
				push @elements, $space."    -- min = 0";
				push @elements, $space."    -- max = $max";
				push @elements, $space."    -- decimals = 0";
				push @elements, $space."	-- rt_owner = true";
				push @elements, $space."},";
			}
		}
		foreach my $element (@elements) {
			print MYFILE "$element\n";
		}
		$ignore = true;
	}
}
print MYFILE "\n";
close MYFILE;

