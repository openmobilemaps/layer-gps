package io.openmobilemaps.gps

import io.openmobilemaps.mapscore.MapsCore

object LayerGps {
	fun initialize() {
		MapsCore.initialize()
		System.loadLibrary("layergps")
	}
}