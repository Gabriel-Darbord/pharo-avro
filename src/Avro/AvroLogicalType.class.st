"
I turn the plain values of a type into more precise objects and back: the days of an int into a Date, for example.
"
Class {
	#name : 'AvroLogicalType',
	#superclass : 'Object',
	#category : 'Avro-Logical types',
	#package : 'Avro',
	#tag : 'Logical types'
}

{ #category : 'instance creation' }
AvroLogicalType class >> for: aSchema [
	"Answer the logical type that the attributes of the schema name. Answer nil when they name none, one that I do not know, or one that does not fit the schema: its values are then plain."

	^ nil
]
