"
I am an amount of time in months, days and milliseconds. The three are not added up, because a month has no fixed number of days, and a day no fixed number of milliseconds. None of them is negative.

```
AvroDuration months: 1 days: 2 milliseconds: 3
```
"
Class {
	#name : 'AvroDuration',
	#superclass : 'Object',
	#instVars : [
		'months',
		'days',
		'milliseconds'
	],
	#category : 'Avro-Logical types',
	#package : 'Avro',
	#tag : 'Logical types'
}

{ #category : 'instance creation' }
AvroDuration class >> months: aNumberOfMonths days: aNumberOfDays milliseconds: aNumberOfMilliseconds [

	^ self new
		  setMonths: aNumberOfMonths days: aNumberOfDays milliseconds: aNumberOfMilliseconds;
		  yourself
]

{ #category : 'comparing' }
AvroDuration >> = anObject [

	^ self class = anObject class and: [
		  months = anObject months and: [ days = anObject days and: [ milliseconds = anObject milliseconds ] ] ]
]

{ #category : 'accessing' }
AvroDuration >> days [

	^ days
]

{ #category : 'comparing' }
AvroDuration >> hash [

	^ (months hash bitXor: days hash) bitXor: milliseconds hash
]

{ #category : 'accessing' }
AvroDuration >> milliseconds [

	^ milliseconds
]

{ #category : 'accessing' }
AvroDuration >> months [

	^ months
]

{ #category : 'printing' }
AvroDuration >> printOn: aStream [

	super printOn: aStream.
	aStream nextPutAll: ('({1} months, {2} days, {3} milliseconds)' format: {
				 months.
				 days.
				 milliseconds })
]

{ #category : 'initialization' }
AvroDuration >> setMonths: aNumberOfMonths days: aNumberOfDays milliseconds: aNumberOfMilliseconds [

	months := aNumberOfMonths.
	days := aNumberOfDays.
	milliseconds := aNumberOfMilliseconds
]
