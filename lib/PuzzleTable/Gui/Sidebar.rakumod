
use v6.d;

=begin pod
=TITLE PuzzleTable::Gui::Sidebar

=head1 Description

The sidebar is a widget to show the roots and their containers. Each container has a set of categories and each category has puzzles. The root is a B<PuzzleTable::Gui::RootExpander> and the container is a B<PuzzleTable::Gui::ContainerExpander>.

Construction of the sidebar:

=item The view is a B<Gnome::Gtk4::ScrolledWindow> with a grid as its child.
  The grid has rows for objects holding a puzzle root. At the start, there
  is only one root at '~/.config/io.github.martimm.puzzle-table/'.
=item Each root object has a grid. The grid has rows for container objects holding category containers.
=item Each grid row in the container object has 5 columns for each category in the container.
=item2 a button to show the puzzles in the category.
=item2 and 4 numbers; The number of puzzles, the number of unplayed puzzles, the number of unfinished puzzles, and the number of finished puzzles.

=end pod
#-------------------------------------------------------------------------------

use PuzzleTable::Types;
use PuzzleTable::Config;
#use PuzzleTable::Config::DragInfo;
use PuzzleTable::Config::Category;
use PuzzleTable::Gui::Category;
#use PuzzleTable::Gui::ContainerExpander;
use PuzzleTable::Gui::RootExpander;

use GnomeTools::Gtk::DND;

use Gnome::GObject::T-value:api<2>;

use Gnome::Gdk4::T-enums:api<2>;

use Gnome::Gtk4::Picture:api<2>;
use Gnome::Gtk4::Tooltip:api<2>;
use Gnome::Gtk4::Button:api<2>;
use Gnome::Gtk4::Label:api<2>;
use Gnome::Gtk4::Grid:api<2>;
use Gnome::Gtk4::Expander:api<2>;
use Gnome::Gtk4::T-enums:api<2>;
use Gnome::Gtk4::ScrolledWindow:api<2>;
use Gnome::Gtk4::DropTarget:api<2>;

use Gnome::N::GlibToRakuTypes:api<2>;
use Gnome::N::N-Object:api<2>;

#-------------------------------------------------------------------------------
unit class PuzzleTable::Gui::Sidebar:auth<github:MARTIMM>;
#also is Gnome::Gtk4::ScrolledWindow;

# Make readable because the mainwindow wants to put it in a grid
has Gnome::Gtk4::ScrolledWindow $.scrolled-window;

has PuzzleTable::Config $!config;

#has Array $!totals;
has Bool $!done-totals;
has Gnome::Gtk4::Grid() $!sidebar-grid;
#has PuzzleTable::Config::DragInfo $!drag-info;

has PuzzleTable::Gui::RootExpander @root-expanders;
#has PuzzleTable::Gui::ContainerExpander @cat-expanders;

#-------------------------------------------------------------------------------
# Initialize from main page
submethod BUILD ( ) {
  $!config .= instance;
#  $!drag-info .= instance;

  $!scrolled-window .= new-scrolledwindow;
#  $!scrolled-window.set-halign(GTK_ALIGN_FILL);
  $!scrolled-window.set-valign(GTK_ALIGN_FILL);
#  $!scrolled-window.set-vexpand(True);
  $!scrolled-window.set-propagate-natural-width(True);

#  $!scrolled-window.set-min-content-width(200);
  $!scrolled-window.set-max-content-width(450);

#  @cat-expanders = ();
}

#-------------------------------------------------------------------------------
method fill-sidebar ( ) {

  my $t0 = now;

  @root-expanders = ();

  #$!totals = [ 0, 0, 0, 0];
  $!done-totals = False;

#  my Gnome::Gtk4::Label $l;
  my Int $expander-color-count = 0; # used to change color of expanders in css
#  my Str $container;

  # Create a new sidebar grid
  $!sidebar-grid .= new-grid;
  $!sidebar-grid.set-name('sidebar');
  $!sidebar-grid.set-size-request( 200, 100);
  $!config.set-css( $!sidebar-grid.get-style-context, :css-class<pt-sidebar>);

  # Loop through all puzzle root directories
  my $nbr-roots = $!config.get-nbr-roots;
  for ^$nbr-roots -> $root-nbr {
    my Str $root-dir = $!config.get-root-path($root-nbr);
#note "$?LINE $nbr-roots, $root-nbr, $root-dir";

#    my $row-count = 0;
    my Gnome::Gtk4::Grid $container-grid .= new-grid;

    # Make the puzzle root expander and set the $container-grid as its child
    my PuzzleTable::Gui::RootExpander $root-expander .= new(
      :$root-dir, :$expander-color-count
    );
#    my Gnome::Gtk4::Expander $root-expander =
#      self.sidebar-root-expander( $root-nbr, $root-dir, $container-grid);
    @root-expanders.push: $root-expander;
#`{{
    # Loop through all containers and make expanders for each of them
    my @containers = $!config.get-containers($root-dir);
    for @containers -> $container {
      my PuzzleTable::Gui::ContainerExpander $cat-expander .= new(
        :$container, :$root-dir, :$expander-color-count
      );

#`{{
      # Fill a grid with categories in $container and $root-dir
      my Gnome::Gtk4::Grid $category-grid = self.set-category-grid(
        $container, $root-dir, $expander-color-count
      );

      my Gnome::Gtk4::Expander $cat-expander = self.sidebar-category-expander(
        $container, $root-dir, $expander-color-count, $category-grid
      );

      # Setup DND target on the expander
      my GnomeTools::Gtk::DND $dnd .= new;
      $dnd.set-droptarget(
        self, $cat-expander, :$dnd, :type<category-expander>
      );

      $dnd.set-droptarget-event(
        self, 'cat-expander-drop', 'drop', :$dnd, :$container, :$root-dir
      );
}}

      $container-grid.attach( $cat-expander, 0, $row-count, 5, 1);

      # Keep the object in an array because of the attributes set in the
      # objects. The returned native object does not have that information.
      @cat-expanders.push: $cat-expander;
      $row-count++;
    }
}}
note "$?LINE $root-nbr, $root-dir, $!config.get-root-title($root-dir);";

    $expander-color-count++;

    $!sidebar-grid.attach( $root-expander, 0, $root-nbr, 1, 1);
  }

  # Display gathered information in a tooltip
  $!done-totals = True;
  $!sidebar-grid.set-tooltip-text(self.process-totals( :report, :receive));
#`{{
  $!sidebar-grid.set-tooltip-text(Q:qq:to/EOTT/);
    Number of puzzles
    Untouched puzzles
    Unfinished puzzles
    Finished puzzles

    Totals
    [ $!totals.join(', ') ]
    EOTT
}}

  # The scroll window widget will always cleanup the child if there was
  # a grid installed before
  $!scrolled-window.set-child($!sidebar-grid);
#note "$?LINE $!sidebar-grid.gist(), ", $!scrolled-window.get-child.gist;
my Gnome::Gtk4::Grid() $sg = $!scrolled-window.get-child;
#note "$?LINE ", $sg.gist;
#note "$?LINE ", $!sidebar-grid.get-child-at( 0, 0).gist;
my Gnome::Gtk4::Expander() $ex = $!sidebar-grid.get-child-at( 0, 0);
#note "$?LINE ", $ex.gist;

  $!config.log("Time to fill sidebar: {(now - $t0).fmt('%.1f sec.')}.");
}

#-------------------------------------------------------------------------------
method sidebar-status (
  Str:D $category, Str:D $container, Str:D $root-dir,
  Gnome::Gtk4::Grid $grid, Int $row-count
) {
  my Gnome::Gtk4::Label $l;

  my @cat-status = $!config.get-category-status(
    $category, $container, $root-dir
  );

  $l .= new-label; $l.set-text(@cat-status[0].fmt('%3d'));
  $grid.attach( $l, 1, $row-count, 1, 1);

  $l .= new-label; $l.set-text(@cat-status[1].fmt('%3d'));
  $grid.attach( $l, 2, $row-count, 1, 1);

  $l .= new-label; $l.set-text(@cat-status[2].fmt('%3d'));
  $grid.attach( $l, 3, $row-count, 1, 1);

  $l .= new-label; $l.set-text(@cat-status[3].fmt('%3d'));
  $l.set-margin-end(10);
  $grid.attach( $l, 4, $row-count, 1, 1);

  if ! $!done-totals {
    my Bool $v = self.process-totals( :set, :a(@cat-status), :receive);
#    $!config.log("Totals check after set @cat-status.raku(): $v");
  }
}

#-------------------------------------------------------------------------------
method clear-button-highlight ( ) {
  # Find the previous category to unselect its selected state.
  my Gnome::Gtk4::Button $button = self.find-current-category-button;
  $!config.unset-css-class( $button.get-style-context, 'cat-select');
}

#-------------------------------------------------------------------------------
# Method to handle a category selection
method select-category (
  Str:D :$category, Str:D :$container, Str:D :$root-dir,
  Gnome::Gtk4::Button :$cat-button
) {
#  $!current-category = $category;
  my $t0 = now;

  # if button is defined, then we can safely clear the previous selected button
  self.clear-button-highlight if ?$cat-button;

  my Str $root-title = $!config.get-root-title($root-dir);
  my Str $title = "Category $category in $container at $root-title";
  $*main-window.application.application-window.set-title($title)
    if ?$*main-window.application.application-window;

  # Clear the puzzle table before showing the puzzles of this category
  $*main-window.table.clear-table;

  # Get the puzzles and send them to the table
  $!config.select-category( $category, $container, $root-dir);
  my Seq $puzzles = $!config.get-puzzles;

  # When button is pressed, this method is called and the button is
  # available. Otherwise, the button is undefined and must be searched for.
  my Gnome::Gtk4::Button $button =
    $cat-button // self.find-current-category-button;
  $!config.set-css( $button.get-style-context, :css-class('cat-select'))
    if ?$button;

  # Fill the puzzle table with new puzzles
  $*main-window.table.add-puzzles-to-table($puzzles);

  $!config.log( "Select category: $category - $container - $root-title", :$t0);
}

#-------------------------------------------------------------------------------
multi method find-current-category-button (
  --> Gnome::Gtk4::Button
) {
  my Gnome::Gtk4::Button() $cat-button;
  my Str $category = $!config.get-current-category;
  my Str $container = $!config.get-current-container;
  my Str $root-dir = $!config.get-current-root;

  my Int $row-count = $!config.get-root-nbr( $root-dir, :title-is-path);
  my Gnome::Gtk4::Expander() $root-expander =
    $!sidebar-grid.get-child-at( 0, $row-count);

  my Int $c-count = 0;
  my @containers = $!config.get-containers($root-dir);
  for @containers -> $c {
    if $container ~~ m/^ $c '_EX_'? $/ {
      my Gnome::Gtk4::Grid() $container-grid = $root-expander.get-child;
      my Gnome::Gtk4::Expander() $container-expander =
        $container-grid.get-child-at( 0, $c-count);

      my Gnome::Gtk4::Grid() $category-grid = $container-expander.get-child;

      # Get categories in for $container and $root-dir.
      my $cat-count = 0;
      my @categories = $!config.get-categories( $container, $root-dir);
      for @categories -> $cat {
        if $cat eq $category {
          $cat-button = $category-grid.get-child-at( 0, $cat-count);
          return $cat-button;
        }

        $cat-count++;
      }
    }

    $c-count++;
  }

  $cat-button
}

#-------------------------------------------------------------------------------
multi method update-sidebar ( Str:D $container ) {
  self.update-sidebar( $container, $!config.get-current-root, :!root-is-title);
}

#-------------------------------------------------------------------------------
multi method update-sidebar (
  Str:D $container, Str:D $root, Bool :$root-is-title = True
) {
  my $t0 = now;
  my Str $root-title;
  my Str $root-dir;
  if $root-is-title {
    $root-title = $root;
    $root-dir = $!config.get-root-path($root-title);
  }

  else {
    $root-title = $!config.get-root-title($root);
    $root-dir = $root;
  }

  # Get the expander of the particular root
  my Int $root-entry = $!config.get-root-nbr($root-title);
note "$?LINE $root-title, $root-entry";

  my PuzzleTable::Gui::RootExpander $root-expander;
  $root-expander = @root-expanders[$root-entry];
  $root-expander.update($container);

  $!config.log( "Time to update sidebar for $container at $root-title", :$t0);
}

#-------------------------------------------------------------------------------
method process-totals (|c) {
  $!config.emit-data( :code(PROCESS_TOTALS), |c);
}







=finish

  # Get the child from the scrolled window which is a grid holding expanders
  # for the root directories.
#  $!sidebar-grid = $!scrolled-window.get-child;

#`{{
#  my Gnome::Gtk4::Expander() $root-expander =
#    $!sidebar-grid.get-child-at( 0, $root-entry);
  # Find the container where the categories need to be updated. To fid the
  # container we must go through all container grids 
  my Gnome::Gtk4::Grid() $container-grid = $root-expander.get-child;
  my $c-count = 0;
  my @containers = $!config.get-containers($root-dir);
  for @containers -> $c {
note "$?LINE $root-dir.IO.basename(), $root-title, $container, $c, $c-count";
    if $container ~~ m/^ $c '_EX_'? $/ {
#      my Gnome::Gtk4::Expander() $container-expander =
#        $container-grid.get-child-at( 0, $c-count);
#      my Gnome::Gtk4::Grid() $category-grid =
#        self.set-category-grid( $container, $root-dir, $root-entry);
#      $container-expander.set-child($category-grid);
my $ri = $!config.get-root-nbr($root-title);
note "$?LINE $ri, $root-title";
#TODO problem @cat-expanders runs over several roots. Need an array of arrays
# to get to proper catagory of the right root
#my Gnome::Gtk4::Expander() $root-expander =
#  $!sidebar-grid.get-child-at( 0, $ri);
      my PuzzleTable::Gui::RootExpander $root-expander = @root-expanders[$ri];
      $root-expander.update-category-grid( $root-entry, $c);

#      $container-expander.set-child($category-grid);

      last;
    }

    $c-count++;
  }
}}


#`{{
#-------------------------------------------------------------------------------
method sidebar-root-expander (
  Int $root-nbr, Str $root-dir, Gnome::Gtk4::Grid $container-grid
  --> Gnome::Gtk4::Expander
) {
  with my Gnome::Gtk4::Expander $expander .= new-expander(Str) {
    given my Gnome::Gtk4::Label $l .= new-label {
      .set-text($!config.get-root-title($root-nbr));
      .set-hexpand(True);
      .set-halign(GTK_ALIGN_START);
      $!config.set-css(
        .get-style-context, :css-class<sidebar-root-expander-label>
      );
    }

    .set-label-widget($l);
    .set-hexpand(True);
    .set-halign(GTK_ALIGN_FILL);

    .set-expanded($!config.is-root-expanded($root-nbr));
    .set-child($container-grid);

#    $!config.set-css( .get-style-context, :css-class<root-expander>);

    .register-signal( self, 'expand-root', 'activate', :$root-nbr);
  }

  $expander
}
}}
#`{{
#-------------------------------------------------------------------------------
method expand-root (
  Gnome::Gtk4::Expander() :_native-object($expander), Int :$root-nbr
) {
  $!config.set-root-expanded(
    $root-nbr, $expander.get-expanded ?? False !! True
  );
#  $!config.set-expand(
#    $container, $root-dir, $expander.get-expanded ?? False !! True
#  );
#note "$?LINE expand root $root-dir";
}
}}
#`{{
#-------------------------------------------------------------------------------
method sidebar-category-expander (
  Str $container, Str $root-dir, Int $expander-color-count,
  Gnome::Gtk4::Grid $category-grid
  --> Gnome::Gtk4::Expander
) {
  with my Gnome::Gtk4::Expander $expander .= new-expander(Str) {
    my Str $css-class = "pt-sidebar-expander-ptr$expander-color-count";
#note "$?LINE $container, $css-class";
#$root-dir.IO.basename
    $!config.set-css( .get-style-context, :$css-class);

    given my Gnome::Gtk4::Label $l .= new-label {
      .set-text($container);
      .set-hexpand(True);
      .set-halign(GTK_ALIGN_START);
      $!config.set-css(
        .get-style-context, :css-class<sidebar-container-expander-label>
      );
    }

    .set-label-widget($l);
    .set-hexpand(True);
    .set-halign(GTK_ALIGN_FILL);

    .set-child($category-grid);
    .set-expanded($!config.is-expanded( $container, $root-dir));

    $!config.set-css( .get-style-context, :css-class<category-expander>);

    .register-signal( self, 'expand-category-container', 'activate', :$container, :$root-dir);
  }

  $expander
}
}}

#`{{
#-------------------------------------------------------------------------------
method cat-expander-drop-accept (
  Gnome::Gdk4::Drop() $drop, GnomeTools::Gtk::DND :$dnd --> Bool
) {
  my Bool $accept = $dnd.check-accept( $drop, 'text');
  $!config.log("Drop on category expander can be accepted: $accept");
  $accept
}
}}
#`{{
#-------------------------------------------------------------------------------
method cat-expander-drop (
  N-Value() $n-value, Rat() $x, Rat() $y,
  Gnome::Gtk4::DropTarget() :_native-object($dt),
  GnomeTools::Gtk::DND :$dnd, Str :$container, Str :$root-dir
  --> Bool
) {

#note "\n$?LINE drop, x, y = $x, $y";
  my ( Bool $internal, Str $value );
  ( $internal, $value ) = $dnd.get-dropped-value( $n-value, $dt);

  my Bool $drop-ok = False;
  if $internal {
    my ( $from-root, $from-container, $from-category, $from-puzzles ) =
       $value.split("_||_");
    $drop-ok = ?$from-puzzles;

#note "Internal drop: $internal\nDropped value:";
#note "  $drop-ok, $from-root, $from-container, $from-category: $from-puzzles";

    # Add category to list. The category is a used to drop puzzles in.
    # Message gets defined if something is wrong.
    my Str $category = 'Drop';
    my Str $msg = $!config.add-category(
      $category, $container, :$root-dir,
      :lockable(
        $!config.is-category-lockable(
          $from-category, $from-container, $from-root
        )
      )
    );

#note $from-puzzles.split(/\s+/).gist;
    # Convert indices to puzzle ids
    my @puzzles = ();
    for $from-puzzles.split(/\s+/)>>.Int -> $item-pos {
      @puzzles.push: $*main-window.table.puzzle-objects.get-string($item-pos);
    }

    # Move puzzle to new category
    for @puzzles -> $puzzle-id {
#note "move puzzle $puzzle-id";

      my PuzzleTable::Config::Category $from-config-category .= new(
        :category-name($from-category),
        :container($from-container),
        :root-dir($from-root)
      );

      $!config.move-puzzle(
        $from-config-category, $category, $container, $root-dir, $puzzle-id
      );
    }

    $*main-window.sidebar.update-sidebar(
      $from-container, $!config.get-root-title($from-root)
    );
    $*main-window.sidebar.update-sidebar(
      $container, $!config.get-root-title($root-dir)
    );

    # Select the source category again to display the changes
    $*main-window.sidebar.select-category(
      :category($from-category), :container($from-container),
      :root-dir($from-root)
    );

    my PuzzleTable::Gui::Category $category-menu .= new;
    $category-menu.category-rename2( $category, $container, $root-dir);
  }

  else {
    note "Dropping $value not accepted";
  }

  $drop-ok
}
}}
#`{{
#-------------------------------------------------------------------------------
method set-category-grid (
  Str $container, Str $root-dir, Int $expander-color-count
  --> Gnome::Gtk4::Grid
) {
  my Int $cat-row-count = 0;
  my Gnome::Gtk4::Grid $category-grid .= new-grid;

  # Get categories in for $container and $root-dir.
  my @categories = $!config.get-categories( $container, $root-dir);
  for @categories -> $category {
    # Each category is a button. When clicked, it shows the puzzles
    # of this category on the puzzle table
    my Gnome::Gtk4::Button $category-button = self!category-button(
      $category, $container, $root-dir, $expander-color-count
    );

    $category-grid.attach( $category-button, 0, $cat-row-count, 1, 1);

    # Setup DND tae=rget on the button
    my GnomeTools::Gtk::DND $dnd .= new;
    $dnd.set-droptarget( self, $category-button, :$dnd, :type<category>);
#    $dnd.set-droptarget-event( self, 'category-drop-accept', 'accept', :$dnd);
    $dnd.set-droptarget-event(
      self, 'category-drop', 'drop', :$dnd, :$category, :$container, :$root-dir
    );

    # Get information of each subcategory
    self.sidebar-status(
      $category, $container, $root-dir, $category-grid,
      $cat-row-count
    );

    $cat-row-count++;
  }

  $category-grid
}
}}
#`{{
#-------------------------------------------------------------------------------
method category-drop (
  N-Value() $n-value, Rat() $x, Rat() $y,
  Gnome::Gtk4::DropTarget() :_native-object($dt),
  GnomeTools::Gtk::DND :$dnd, Str :$category, Str :$container, Str :$root-dir
  --> Bool
) {
#note "\n$?LINE drop, x, y = $x, $y";
  my ( Bool $internal, Str $value );
  ( $internal, $value ) = $dnd.get-dropped-value( $n-value, $dt);

  my Bool $drop-ok = False;

  # Are we moving puzzles around?
  if $internal {
    my ( $from-root, $from-container, $from-category, $from-puzzles ) =
       $value.split("_||_");
    $drop-ok = ?$from-puzzles;

#note "Internal drop: $internal\nDropped value:";
#note "  $drop-ok, $from-root, $from-container, $from-category: $from-puzzles";

#note $from-puzzles.split(/\s+/).gist;
    my @puzzles = ();
    for $from-puzzles.split(/\s+/)>>.Int -> $item-pos {
      @puzzles.push: $*main-window.table.puzzle-objects.get-string($item-pos);
    }

    for @puzzles -> $puzzle-id {
#note "move puzzle $puzzle-id";

      my PuzzleTable::Config::Category $from-config-category .= new(
        :category-name($from-category),
        :container($from-container),
        :root-dir($from-root)
      );

      $!config.move-puzzle(
        $from-config-category, $category, $container, $root-dir, $puzzle-id
      );
    }

    $*main-window.sidebar.update-sidebar(
      $from-container, $!config.get-root-title($from-root)
    );
    $*main-window.sidebar.update-sidebar(
      $container, $!config.get-root-title($root-dir)
    );

    # Select the source category again to display the changes
    $*main-window.sidebar.select-category(
      :category($from-category), :container($from-container),
      :root-dir($from-root)
    );
  }

  # Or are they from abroad, i.e. imported puzzles?
  else {
    # Recalculate the status because there are added puzzles
    my Array $status-before = $!config.get-category-status(
      $category, $container, $root-dir
    );

    # Importing puzzles from disk using DND
    $!config.select-category( $category, $container, $root-dir);

    my regex puzzle-regex { $<puzzle-path> = ['/' .*? '.puzzle'] };
    while $value ~~ m/ <puzzle-regex> / {
      my Str $puzzle-path = $/<puzzle-regex><puzzle-path>.Str;
      note "$?LINE $puzzle-path";
      $value ~~ s/$puzzle-path//;

      my Str $puzzle-id = $!config.add-puzzle($puzzle-path);
      $*main-window.table.add-puzzle-to-table( $category, $puzzle-id);
    }

    # Recalculate the status because there are added puzzles
    my Array $status-after = $!config.get-category-status(
      $category, $container, $root-dir
    );

    # The images come from outside so only the total and untouched puzzles
    # must be updated
#note "$?LINE $status-before[0] -> $status-after[0]";

    my UInt $t = $status-after[0] - $status-before[0];
    my Bool $v = self.process-totals( :set, :a( $t, $t, 0, 0), :receive);
    $!config.log("Totals check after set [ $t, $t, 0, 0]: $v");

#note "$?LINE update DND: $category, $container, $root-dir";
    $*main-window.sidebar.select-category( :$category, :$container, :$root-dir);
    $*main-window.sidebar.update-sidebar(
      $container, $root-dir, :!root-is-title
    );

    $drop-ok = True;
  }

  $drop-ok
}
}}
#`{{
#-------------------------------------------------------------------------------
method drop-accept (
  Gnome::Gdk4::Drop() $drop, GnomeTools::Gtk::DND :$dnd, Str :$type --> Bool
) {
  my Bool $accept = $dnd.check-accept( $drop, 'text');
  $!config.log("Drop on $type can be accepted: $accept");
  $accept
}
}}
#`{{
#-------------------------------------------------------------------------------
# Notion for all drop targets
method drop-enter ( Rat() $x, Rat() $y --> UInt ) {
note "Enter dropzone at $x, $y";
  GDK_ACTION_MOVE;
}
}}
#`{{
#-------------------------------------------------------------------------------
# Make a category button to display the puzzles in this category
method !category-button (
  Str:D $category, Str:D $container, Str:D $root-dir, Int $expander-color-count
  --> Gnome::Gtk4::Button
) {
#note "$?LINE $category, $category, $container, $root-dir";

  with my Gnome::Gtk4::Button $cat-button .= new-button {
    $!config.set-css(
      .get-style-context,
      :css-class('pt-sidebar-container-button')
    );

    with my Gnome::Gtk4::Label $l .= new-label {
      .set-text($category);
#      .set-halign(GTK_ALIGN_START);
#      .set-justify(GTK_JUSTIFY_LEFT);
      .set-hexpand(True);
      .set-max-width-chars(25);
#      .set-ellipsize(True);

#        :css-class('pt-sidebar-category-label')
      $!config.set-css(
        .get-style-context,
        :css-class("pt-sidebar-expander-ptr$expander-color-count")
      );
    }

    .set-child($l);
    .set-hexpand(True);
    .set-halign(GTK_ALIGN_FILL);
    .set-has-tooltip(True);

    $!config.set-css(
      .get-style-context, :css-class('pt-sidebar-expander-button')
    );

    .register-signal(
      self, 'show-tooltip', 'query-tooltip', :$category, :$container, :$root-dir
    );
    .register-signal(
      self, 'select-category', 'clicked',
      :$category, :$container, :$root-dir, :$cat-button
    );
  }

  $cat-button
}
}}

#`{{
#-------------------------------------------------------------------------------
method expand-category-container (
  Gnome::Gtk4::Expander() :_native-object($expander), Str :$container,
  Str :$root-dir
) {
  $!config.set-expand(
    $container, $root-dir, $expander.get-expanded ?? False !! True
  );
}
}}
#`{{
#-------------------------------------------------------------------------------
method show-tooltip (
  Int $x, Int $y, gboolean $kb-mode, Gnome::Gtk4::Tooltip() $tooltip,
  Str :$category, Str :$container, Str :$root-dir
  --> gboolean
) {
  my Str $puzzle-image-name = $!config.get-puzzle-image(
    $category, $container, $root-dir
  );
  if ?$puzzle-image-name {
    my Gnome::Gtk4::Picture $p .= new-picture;
    $p.set-filename($puzzle-image-name);
    $tooltip.set-custom($p);
  }

  True
}
}}
#`{{
#-------------------------------------------------------------------------------
# Method to handle a category selection
method set-category ( Str:D $category, Str:D $container, Str :$root-dir ) {

#  # Fill the sidebar in case there is a new entry
#  self.fill-sidebar;
  self.select-category( :$category, :$container, :$root-dir);
}
}}

