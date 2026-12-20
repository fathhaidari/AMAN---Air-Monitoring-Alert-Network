<?php
require __DIR__.'/core.php';
$db = db();
if (!$db->query("SELECT GET_LOCK('db_aman.simulator',0)")->fetchColumn()) exit(1);
do {
    tick($db);
    if (in_array('--once',$argv,true)) break;
    sleep(3);
} while (true);

