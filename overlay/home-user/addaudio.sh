#!/bin/sh
/usr/sbin/gpasswd -a user audio
id user
ls -l /dev/snd/
