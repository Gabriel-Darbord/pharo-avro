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

{ #category : 'resolving' }
AvroLogicalType >> conflictWith: aLogicalType [
	"Answer why I cannot read what was written with the other type, or nil."

	^ nil
]

{ #category : 'resolving' }
AvroLogicalType >> logicalTypeForDataOf: aLogicalType [
	"Answer the logical type that reads what was written with the other one, which may be nil. It is the other one when its values are of the same kind as mine."

	^ (aLogicalType isNotNil and: [ aLogicalType valueKind = self valueKind ])
		  ifTrue: [ aLogicalType ]
		  ifFalse: [ self ]
]
