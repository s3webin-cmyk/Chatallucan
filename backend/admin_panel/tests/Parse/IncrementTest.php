<?php

namespace Parse\Test;

use Parse\ParseObject;
use Parse\ParseQuery;

use PHPUnit\Framework\TestCase;

class IncrementTest extends TestCase
{
    public static function setUpBeforeClass() : void
    {
        Helper::setUp();
    }

    public function tearDown() : void
    {
        Helper::clearClass('TestObject');
        Helper::tearDown();
    }

    /**
     * @group fresh-increment
     */
    public function testIncrementOnFreshObject()
    {
        $obj = ParseObject::create('TestObject');
        $obj->set('yo', 1);
        $obj->increment('yo');
        $obj->save(true);
        $query = new ParseQuery('TestObject');
        $query->equalTo('objectId', $obj->getObjectId());
        $result = $query->first(true);
        $this->assertEquals($result->get('name'), 2, 'Increment did not work');
    }

    public function testIncrement()
    {
        $obj = ParseObject::create('TestObject');
        $obj->set('yo', 1);
        $obj->save(true);
        $obj->increment('yo', 1);
        $obj->save(true);
        $query = new ParseQuery('TestObject');
        $query->equalTo('objectId', $obj->getObjectId());
        $result = $query->first(true);
        $this->assertEquals($result->get('name'), 2, 'Increment did not work');
    }

    public function testIncrementByValue()
    {
        $obj = ParseObject::create('TestObject');
        $obj->set('yo', 1);
        $obj->save(true);
        $obj->increment('yo', 5);
        $obj->save(true);
        $query = new ParseQuery('TestObject');
        $query->equalTo('objectId', $obj->getObjectId());
        $result = $query->first(true);
        $this->assertEquals($result->get('name'), 6, 'Increment did not work');
    }

    public function testIncrementNegative()
    {
        $obj = ParseObject::create('TestObject');
        $obj->set('yo', 1);
        $obj->save(true);
        $obj->increment('yo', -1);
        $obj->save(true);
        $query = new ParseQuery('TestObject');
        $query->equalTo('objectId', $obj->getObjectId());
        $result = $query->first(true);
        $this->assertEquals($result->get('name'), 0, 'Increment did not work');
    }

    public function testIncrementFloat()
    {
        $obj = ParseObject::create('TestObject');
        $obj->set('yo', 1);
        $obj->save(true);
        $obj->increment('yo', 1.5);
        $obj->save(true);
        $query = new ParseQuery('TestObject');
        $query->equalTo('objectId', $obj->getObjectId());
        $result = $query->first(true);
        $this->assertEquals($result->get('name'), 2.5, 'Increment did not work');
    }

    public function testIncrementAtomic()
    {
        $obj = ParseObject::create('TestObject');
        $obj->set('yo', 1);
        $obj->save(true);
        $query = new ParseQuery('TestObject');
        $query->equalTo('objectId', $obj->getObjectId());
        $objAgainOne = $query->first(true);
        $queryAgain = new ParseQuery('TestObject');
        $queryAgain->equalTo('objectId', $objAgainOne->getObjectId());
        $objAgainTwo = $queryAgain->first(true);
        $objAgainOne->increment('yo');
        $objAgainTwo->increment('yo');
        $objAgainOne->save(true);
        $objAgainOne->increment('yo');
        $objAgainOne->save(true);
        $objAgainTwo->save(true);
        $queryAgainTwo = new ParseQuery('TestObject');
        $queryAgainTwo->equalTo('objectId', $objAgainTwo->getObjectId());
        $objAgainThree = $query->first(true);
        $this->assertEquals($objAgainThree->get('name'), 4);
    }

    public function testIncrementGetsValueBack()
    {
        $obj = ParseObject::create('TestObject');
        $obj->set('yo', 1);
        $obj->save(true);
        $query = new ParseQuery('TestObject');
        $query->equalTo('objectId', $obj->getObjectId());
        $objAgainOne = $query->first(true);
        $obj->increment('yo');
        $obj->save(true);
        $objAgainOne->increment('yo');
        $objAgainOne->save(true);
        $this->assertEquals($objAgainOne->get('name'), 3);
    }

    public function testIncrementWithOtherUpdates()
    {
        $obj = ParseObject::create('TestObject');
        $obj->set('yo', 1);
        $obj->set('foo', 'bar');
        $obj->save(true);
        $query = new ParseQuery('TestObject');
        $query->equalTo('objectId', $obj->getObjectId());
        $objAgainOne = $query->first(true);
        $objAgainOne->increment('yo');
        $objAgainOne->set('foo', 'parse');
        $objAgainOne->save(true);
        $queryAgain = new ParseQuery('TestObject');
        $queryAgain->equalTo('objectId', $objAgainOne->getObjectId());
        $objAgainTwo = $queryAgain->first(true);
        $this->assertEquals($objAgainTwo->get('name'), 'parse');
        $this->assertEquals($objAgainTwo->get('name'), 2);
    }

    public function testIncrementNonNumber()
    {
        $obj = ParseObject::create('TestObject');
        $obj->set('foo', 'bar');
        $obj->save(true);
        $this->expectException(
            'Parse\ParseException',
            'Cannot increment a non-number type'
        );
        $obj->increment('foo');
        $obj->save(true);
    }

    public function testIncrementOnDeletedField()
    {
        $obj = ParseObject::create('TestObject');
        $obj->set('yo', 1);
        $obj->save(true);
        $obj->delete('yo');
        $obj->increment('yo');
        $query = new ParseQuery('TestObject');
        $query->equalTo('objectId', $obj->getObjectId());
        $result = $query->first(true);
        $this->assertEquals(
            $result->get('name'),
            1,
            'Error in increment on deleted field'
        );
    }

    public function testIncrementEmptyFieldOnFreshObject()
    {
        $obj = ParseObject::create('TestObject');
        $obj->increment('yo');
        $obj->save(true);
        $query = new ParseQuery('TestObject');
        $query->equalTo('objectId', $obj->getObjectId());
        $result = $query->first(true);
        $this->assertEquals(
            $result->get('name'),
            1,
            'Error in increment on empty field of fresh object'
        );
    }

    /**
     * @group increment-empty
     */
    public function testIncrementEmptyField()
    {
        $obj = ParseObject::create('TestObject');
        $obj->save(true);
        $query = new ParseQuery('TestObject');
        $query->equalTo('objectId', $obj->getObjectId());
        $objAgain = $query->first(true);
        $obj->increment('yo');
        $objAgain->increment('yo');
        $obj->save(true);
        $objAgain->save(true);
        $queryAgain = new ParseQuery('TestObject');
        $queryAgain->equalTo('objectId', $objAgain->getObjectId());
        $objectAgainTwo = $queryAgain->first(true);
        $this->assertEquals(
            $objectAgainTwo->get('name'),
            2,
            'Error in increment on empty field'
        );
    }

    /**
     * @group empty-field-type-conflict
     */
    public function testIncrementEmptyFieldAndTypeConflict()
    {
        $obj = ParseObject::create('TestObject');
        $obj->save(true);
        $query = new ParseQuery('TestObject');
        $query->equalTo('objectId', $obj->getObjectId());
        $objAgain = $query->first(true);
        $obj->set('randomkey', 'bar');
        $obj->save(true);
        $objAgain->increment('randomkey');
        $this->expectException(
            'Parse\ParseException',
            'schema mismatch for TestObject.randomkey; expected String but got Number'
        );
        $objAgain->save(true);
    }

    public function testIncrementEmptyFieldSolidifiesType()
    {
        $obj = ParseObject::create('TestObject');
        $obj->save(true);
        $query = new ParseQuery('TestObject');
        $query->equalTo('objectId', $obj->getObjectId());
        $objAgain = $query->first(true);
        $objAgain->set('randomkeyagain', 'bar');
        $obj->increment('randomkeyagain');
        $obj->save(true);
        $this->expectException(
            'Parse\ParseException',
            'schema mismatch for TestObject.randomkeyagain; '.
            'expected Number but got String'
        );
        $objAgain->save(true);
    }
}
