#------------------------------------------------------------------------------
# <copyright file="makefile" company="Atheros">
#    Copyright (c) 2005-2008 Atheros Corporation.  All rights reserved.
# 
# This program is free software; you can redistribute it and/or modify
# it under the terms of the GNU General Public License version 2 as
# published by the Free Software Foundation;
#
# Software distributed under the License is distributed on an "AS
# IS" basis, WITHOUT WARRANTY OF ANY KIND, either express or
# implied. See the License for the specific language governing
# rights and limitations under the License.
#
#
#------------------------------------------------------------------------------
#==============================================================================
# Author(s): ="Atheros"
#==============================================================================
CC := $(ATH_CROSS_COMPILE_TYPE)gcc

# Build a single eeprom binary that works with all
# known targets for which header files are available.

eeprom: eeprom.o AR6001def.o AR6002def.o AR6003def.o
	$(CC) -g -Wall -o eeprom eeprom.o AR600?def.o

eeprom.o: eeprom.c
	@$(CC) -g -Wall -I../../include -I../../os/linux/include -I../../../include -c eeprom.c

AR6001def.o:
	@if [ -e ../../../include/AR6001/hw ]; then \
	    $(CC) -g -Wall -I../../include -I../../os/linux/include -I../../../include -c AR6001def.c; \
	else \
	    echo "SKIP eeprom support for AR6001"; \
	fi

AR6002def.o:
	@if [ -e ../../../include/AR6002/hw2.0 ]; then \
	    $(CC) -g -Wall -I../../include -I../../os/linux/include -I../../../include -c AR6002def.c; \
	else \
	    echo "SKIP eeprom support for AR6002"; \
	fi

AR6003def.o:
	@if [ -e ../../../include/AR6002/hw4.0 ]; then \
	    $(CC) -g -Wall -I../../include -I../../os/linux/include -I../../../include -c AR6003def.c; \
	else \
	    echo "SKIP eeprom support for AR6003"; \
	fi
	
clean:
	rm -f *.o \
	rm eeprom

	
